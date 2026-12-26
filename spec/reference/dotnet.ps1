# JapaneseLunisolarCalendar numbers months sequentially, including the leap month.
$ErrorActionPreference = 'Stop'
$calendar = [System.Globalization.JapaneseLunisolarCalendar]::new()
$year = 1960
for ($d = [datetime]::new(1960,1,28); $d -le $calendar.MaxSupportedDateTime; $d = $d.AddDays(1)) {
    $month = $calendar.GetMonth($d)
    $day = $calendar.GetDayOfMonth($d)
    if ($month -eq 1 -and $day -eq 1) { $year = $d.Year }
    if ($cachedYear -ne $year) {
        # July is inside this lunar year, including across the 2019 era change.
        $mid = [datetime]::new($year,7,1)
        $leap = $calendar.GetLeapMonth($calendar.GetYear($mid), $calendar.GetEra($mid))
        $cachedYear = $year
    }
    $separator = if ($month -eq $leap) { '=' } else { '-' }
    if ($leap -gt 0 -and $month -ge $leap) { $month-- }
    '{0:yyyy-MM-dd} {1}-{2:00}{3}{4:00}' -f $d, $year, $month, $separator, $day
}
