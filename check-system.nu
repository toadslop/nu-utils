export def system-check () {
  
  systemd-check
  journal-check
}

export def systemd-check () {
  let failed_units: list<record<UNIT: string>> = systemctl --failed --output json | from json
  if ($failed_units | length) > 0 {
    print "⚠️ Failed systemd units:"
    for $unit in $failed_units {
      print $unit
    }
  } else {
    print "✅ No failed systemd units"
  }
  print "\n"
}

export def journal-check () {
  let ignore_file = $"($env.HOME)/.config/journal-check/ignore_patterns.txt"
  mut logs = journalctl --boot --priority=warning --no-pager

  let filtered = if ($ignore_file | path exists) {
    $logs | rg -v -F -f $ignore_file
  } else {
    $logs
  }

  if ($filtered | lines | length) > 0 {
    print "⚠️ Warning and error logs from journalctl:"
    print $filtered
  } else {
    print "✅ No warning or error logs in journalctl"
  }
  print "\n"
}