# frozen_string_literal: true

require "yard"
require "erb"
require "cgi"
require "fileutils"
$LOAD_PATH.unshift File.expand_path("../lib", __dir__)
require "qreki"

Dir.chdir(File.expand_path("..", __dir__))
YARD.parse("lib/**/*.rb")

def h(value)
  CGI.escapeHTML(value.to_s)
end

def anchor(value)
  value.to_s.b.each_byte.map do |b|
    b.chr.match?(/[a-zA-Z0-9_]/) ? b.chr : "_%02x" % b
  end.join
end

def check(condition, message)
  abort "API documentation: #{message}" unless condition
end

def documented(path)
  doc = YARD::Registry.at(path)
  check(doc && !doc.docstring.to_s.strip.empty? && !doc.tag(:private), "#{path} 説明なし")
  doc
end

def display_result(value)
  case value
  when Qreki::LunarDate, Date, Time then value.to_s
  when Qreki::LunarMonth then "#{value.year}年#{'閏' if value.leap?}#{value.month}月（#{value.days}日）"
  when Qreki::LunarYear then "旧暦#{value.year}年（#{value.days}日）"
  when Array then "[" + value.map { |v| display_result(v) }.join(", ") + "]"
  when Hash then "{" + value.map { |k,v| "#{display_result(k)} => #{display_result(v)}" }.join(", ") + "}"
  else value.inspect
  end
end

# Derive the public surface from Ruby so a missing YARD node cannot evade CI.
def entries(owner)
  methods = owner.singleton_methods(false).map { |n| [".", owner.method(n)] }
  names = owner.public_instance_methods(false)
  names << :initialize if owner.private_instance_methods(false).include?(:initialize)
  methods.concat(names.map { |n| ["#", owner.instance_method(n)] })
  methods.filter_map do |scope, method|
    name = method.name.to_s
    path = "#{owner}#{scope}#{name}"
    doc = documented(path)
    # A single attr_accessor documents both the reader and writer.
    next if name.match?(/\A\w+=\z/) && owner.public_instance_methods(false).include?(name.delete_suffix("=").to_sym)

    args = method.parameters.reject { |kind, _| kind == :block }.map { |_, arg| arg.to_s }
    params = doc.tags(:param)
    check(params.map(&:name).sort == args.sort, "#{path} 引数の不一致 #{args}")
    check(doc.tag(:return), "#{path} @return なし")
    (params + doc.tags(:return) + doc.tags(:raise)).each do |tag|
      check(!Array(tag.types).empty? && !tag.text.to_s.strip.empty?, "#{path} @#{tag.tag_name} 型・説明なし")
    end
    example = doc.tag(:example)&.text
    check(!example.to_s.strip.empty?, "#{path} @example なし")
    signature = doc.signature.sub(/\Adef (?:self\.)?[^ (]+/, name)
    if name == "initialize"
      scope = "."
      signature = signature.sub("initialize", "new")
    end
    signature = "#{owner}#{scope}#{signature}"
    # Examples are repository code, executed during generation only.
    value = eval(example, binding, doc.file, doc.line)
    result = display_result(value) unless example.include?(".today") || name == "hash"
    { name: name, id: anchor(path), signature: signature, doc: doc, example: example,
      result: result, alias_of: (method.original_name if method.original_name != method.name),
      writable: owner.public_instance_methods(false).include?("#{name}=".to_sym) }
  end.sort_by { |e| [e[:signature].include?(".new(") ? 0 : 1, e[:name]] }
end

owners = [Qreki, Qreki::LunarDate, Qreki::LunarYear, Qreki::LunarMonth, Qreki::Qrk, Qreki::Srk]
internal = [Qreki::Astronomy]
check(YARD::Registry.at("Qreki::Astronomy").tag(:private), "Astronomy は内部用です")
YARD::Registry.all(:class, :module).each do |obj|
  next if internal.map(&:name).include?(obj.path)
  owners << Object.const_get(obj.path) unless owners.map(&:name).include?(obj.path)
end
sections = {}
owners.each do |owner|
  documented(owner.name)
  sections[owner.name] = entries(owner)
end
low = %w[calc_chu calc_saku longitude_sun longitude_moon normalization_angle ymdt2jd jd2ymdt calc_kyureki]
sections["天文計算"] = sections["Qreki"].select { |e| low.include?(e[:name]) }
sections["Qreki"] -= sections["天文計算"]
total = sections.values.sum(&:size)
html = ERB.new(File.read("script/api.html.erb"), trim_mode: "-").result(binding)
FileUtils.mkdir_p("doc/api")
File.write("doc/api/index.html", html)
puts "Generated doc/api/index.html (#{total} entries)"
