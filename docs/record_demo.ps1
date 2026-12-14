$ErrorActionPreference = 'Stop'
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
$docsDir = "d:\Projects\sales-management\mobile\docs"
$shotsDir = "$docsDir\screenshots"
New-Item -ItemType Directory -Force -Path $shotsDir | Out-Null

function Tap($x, $y, $waitMs = 900) {
  & $adb shell input tap $x $y
  Start-Sleep -Milliseconds $waitMs
}

function Swipe($x1, $y1, $x2, $y2, $durMs = 350, $waitMs = 900) {
  & $adb shell input swipe $x1 $y1 $x2 $y2 $durMs
  Start-Sleep -Milliseconds $waitMs
}

function Get-UiXml() {
  & $adb shell uiautomator dump /sdcard/ui.xml | Out-Null
  $xmlText = (& $adb shell cat /sdcard/ui.xml) -join "`n"
  return [xml]$xmlText
}

function Wait-For-Loaded($pattern, $maxWaitMs = 9000) {
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  while ($sw.ElapsedMilliseconds -lt $maxWaitMs) {
    try {
      $doc = Get-UiXml
      $hasProgress = $doc.SelectNodes("//node[@class='android.widget.ProgressBar']").Count -gt 0
      $nodes = $doc.SelectNodes("//node[@content-desc!='' or @text!='']")
      $matched = $false
      foreach ($n in $nodes) {
        $lbl = if ($n.text) { $n.text } else { $n.'content-desc' }
        if ($lbl -match $pattern) { $matched = $true; break }
      }
      if ($matched -and -not $hasProgress) {
        Start-Sleep -Milliseconds 350
        return $true
      }
    } catch {}
    Start-Sleep -Milliseconds 450
  }
  Write-Warning "Timed out waiting for: $pattern"
  return $false
}

function Shot($name) {
  $out = "$shotsDir\$name.png"
  cmd /c "`"$adb`" exec-out screencap -p > `"$out`""
  $kb = [math]::Round((Get-Item $out).Length / 1KB, 1)
  Write-Host "Captured $name.png ($kb KB)"
}

function Find-And-Tap($pattern, $waitMs = 1000, $pickLast = $false) {
  $doc = Get-UiXml
  $nodes = $doc.SelectNodes("//node[@content-desc!='' or @text!='']")
  $matched = @()
  foreach ($n in $nodes) {
    $lbl = if ($n.text) { $n.text } else { $n.'content-desc' }
    if ($lbl -match $pattern -and $n.bounds -match '\[(\d+),(\d+)\]\[(\d+),(\d+)\]') {
      $cx = [int](([int]$matches[1] + [int]$matches[3]) / 2)
      $cy = [int](([int]$matches[2] + [int]$matches[4]) / 2)
      $matched += [PSCustomObject]@{ lbl = $lbl; x = $cx; y = $cy }
    }
  }
  if ($matched.Count -gt 0) {
    $target = if ($pickLast) { $matched[-1] } else { $matched[0] }
    Write-Host "Found '$($target.lbl)' -> tap ($($target.x), $($target.y))"
    Tap $target.x $target.y $waitMs
    return $true
  }
  Write-Warning "Could not find UI element matching: $pattern"
  return $false
}

function Start-Rec($remotePath) {
  & $adb shell rm -f $remotePath 2>$null
  $proc = Start-Process -FilePath $adb -ArgumentList @("shell", "screenrecord", "--bit-rate", "4000000", "--size", "720x1600", $remotePath) -PassThru -NoNewWindow
  Start-Sleep -Milliseconds 800
  return $proc
}

function Stop-Rec($proc, $remotePath, $localPath) {
  cmd /c "`"$adb`" shell pkill -2 screenrecord >nul 2>&1"
  Start-Sleep -Seconds 2
  if (-not $proc.HasExited) { $proc.Kill() }
  & $adb pull $remotePath $localPath
}

$timeline = [System.Collections.ArrayList]::new()
$globalOffset = 0.0

function Add-Segment($clipSw, $startT, $title, $narration, $subtitle) {
  $endT = [math]::Round($clipSw.Elapsed.TotalSeconds, 2)
  [void]$timeline.Add([PSCustomObject]@{
    start = [math]::Round($globalOffset + $startT, 2)
    end   = [math]::Round($globalOffset + $endT, 2)
    title = $title
    narration = $narration
    subtitle  = $subtitle
  })
  return $endT
}

# Ensure GPS + clean app start
& $adb shell pm grant com.nexsales.nexsales_mobile android.permission.ACCESS_FINE_LOCATION 2>$null
& $adb shell pm grant com.nexsales.nexsales_mobile android.permission.ACCESS_COARSE_LOCATION 2>$null
& $adb emu geo fix 77.6408 12.9719 | Out-Null
& $adb shell am force-stop com.nexsales.nexsales_mobile
Start-Sleep -Seconds 1
& $adb shell am start -n com.nexsales.nexsales_mobile/.MainActivity | Out-Null
Wait-For-Loaded "Daily Attendance|Today's Sales|NexSales" 10000 | Out-Null

# Ensure Light Theme is active before recording (toggle off if Dark Theme switch is checked)
Tap 972 2169 1200
Wait-For-Loaded "Dark Theme" 6000 | Out-Null
$doc = Get-UiXml
$darkSwitch = $doc.SelectSingleNode("//node[contains(@content-desc,'Dark Theme') or contains(@text,'Dark Theme')]")
if ($darkSwitch -and $darkSwitch.checked -eq 'true') {
  Write-Host "Switching Dark Theme OFF for crisp Light Mode manual..."
  Tap 540 1654 1000
}
Tap 108 2169 1200
Wait-For-Loaded "Daily Attendance" 8000 | Out-Null

# ==============================================================================
# CLIP 1: Home Dashboard, Notifications, Beats & Retailers, Retailer Detail
# ==============================================================================
Write-Host "=== Recording Clip 1 ==="
$rec1 = Start-Rec "/sdcard/clip1.mp4"
$sw = [System.Diagnostics.Stopwatch]::StartNew()
$t0 = 0.0

# 1. Home Dashboard
Wait-For-Loaded "Today's Sales" 8000 | Out-Null
Shot "01_dashboard"
Swipe 540 1600 540 900 400 1000
Swipe 540 900 540 1600 400 1000
$t0 = Add-Segment $sw $t0 "Home Dashboard" `
  "Welcome to NexSales Field. The Home Dashboard displays your daily attendance status, assigned beat progress, live sales metrics, and quick action shortcuts." `
  "Home Dashboard: Attendance status, beat progress, live sales KPIs & Quick Actions."

# 2. Notifications & Announcements
Tap 1017 202 1000
Wait-For-Loaded "Notifications|No notifications|Mark all read|Order|System" 8000 | Out-Null
Shot "13_notifications"
Find-And-Tap "Announcements" 1000 | Out-Null
Start-Sleep -Milliseconds 900
Tap 74 202 1000
$t0 = Add-Segment $sw $t0 "Notifications & Announcements" `
  "Tap the bell icon to view real-time order alerts and company-wide announcements." `
  "Notifications & Announcements: Real-time alerts and team updates."

# 3. Beats & Retailers
Tap 324 2169 1000
Wait-For-Loaded "ABC Supermarket|All Retailers" 8000 | Out-Null
Shot "02_beats"
Swipe 540 1500 540 1000 350 800
Swipe 540 1000 540 1500 350 800
$t0 = Add-Segment $sw $t0 "Beats & Retailers" `
  "Under Beats, field executives can view assigned territories, filter retailers by beat, or search outlets by name." `
  "Beats & Retailers: Filter assigned routes and search retail outlets."

# 4. Retailer Detail & Visit Check-In / Check-Out
Find-And-Tap "ABC Supermarket" 1000 | Out-Null
Wait-For-Loaded "Credit Limit|Check In Visit|Check Out Visit" 8000 | Out-Null
Shot "03_retailer_detail"
if (Find-And-Tap "Check In Visit" 1500) {
  Wait-For-Loaded "Check Out Visit" 8000 | Out-Null
  Shot "03b_visit_checkin"
  if (Find-And-Tap "Check Out Visit" 1000) {
    Wait-For-Loaded "Complete Visit|Payment Collected|Complete" 6000 | Out-Null
    Shot "03c_visit_checkout_modal"
    Find-And-Tap "Complete" 1500 $true | Out-Null
  }
}
Tap 74 202 1000
$t0 = Add-Segment $sw $t0 "Retailer Visit & Payment" `
  "Selecting a retailer opens its profile with credit limits, GPS coordinates, and one-tap Visit Check-In and Check-Out with payment collection." `
  "Retailer Detail: Check-In, record store visits, and collect payments."

Stop-Rec $rec1 "/sdcard/clip1.mp4" "$docsDir\clip1.mp4"
$globalOffset += [math]::Round($sw.Elapsed.TotalSeconds, 2)

# ==============================================================================
# CLIP 2: Catalog, Live Order Creation, All 4 Order Statuses, Order Detail & Cancel
# ==============================================================================
Write-Host "=== Recording Clip 2 ==="
$rec2 = Start-Rec "/sdcard/clip2.mp4"
$sw = [System.Diagnostics.Stopwatch]::StartNew()
$t0 = 0.0

# 5. Product Catalog
Tap 540 2169 1000
Wait-For-Loaded "Classic Salted|Pure Alphonso" 8000 | Out-Null
Shot "04_catalog"
Swipe 540 1500 540 900 400 800
Swipe 540 900 540 1500 400 800
$t0 = Add-Segment $sw $t0 "Product Catalog" `
  "The Product Catalog lists all active SKUs with live warehouse stock levels, category filters, and selling prices." `
  "Product Catalog: Live stock availability, pricing & SKU search."

# 6. Create New Order Live
Tap 756 2169 1000
Tap 861 1948 1200
Wait-For-Loaded "Pure Alphonso|Classic Salted" 8000 | Out-Null
Shot "06_create_order"
Tap 938 931 600
Tap 938 931 700
Tap 815 2169 2000
Wait-For-Loaded "SO-" 8000 | Out-Null
$t0 = Add-Segment $sw $t0 "Create Sales Order" `
  "To place an order, tap New Order, choose the retailer, adjust product quantities, and tap Submit Order. The order is created immediately with Submitted status." `
  "Create Order: Select retailer, add SKUs, and submit a live sales order."

# 7. All 4 Order Statuses (All, Submitted, Confirmed, Delivered, Cancelled)
Tap 126 344 1000
Wait-For-Loaded "SO-" 8000 | Out-Null
Shot "05_orders_all"

Tap 346 344 1000
Wait-For-Loaded "SO-" 8000 | Out-Null
Shot "05a_orders_submitted"

Tap 602 344 1000
Wait-For-Loaded "SO-" 8000 | Out-Null
Shot "05b_orders_confirmed"

Tap 850 344 1000
Wait-For-Loaded "SO-" 8000 | Out-Null
Shot "05c_orders_delivered"

Swipe 950 344 200 344 300 800
Find-And-Tap "Cancelled" 1000 | Out-Null
Wait-For-Loaded "SO-" 8000 | Out-Null
Shot "05d_orders_cancelled"
Swipe 200 344 950 344 300 800
$t0 = Add-Segment $sw $t0 "All Order Statuses" `
  "In Sales Orders, filter tabs track every stage of the order lifecycle: All, Submitted, Confirmed, Delivered, and Cancelled." `
  "Order Lifecycle: Filter Submitted, Confirmed, Delivered & Cancelled orders."

# 8. Order Detail & Cancel Order
Tap 346 344 1000
Wait-For-Loaded "SO-" 8000 | Out-Null
Tap 540 568 1200
Wait-For-Loaded "Order Items|Subtotal|Grand Total|SO-" 8000 | Out-Null
Shot "05e_order_detail"
Swipe 540 1600 540 700 350 900
if (Find-And-Tap "Cancel Order" 1200) {
  Wait-For-Loaded "Back" 5000 | Out-Null
  Shot "05f_cancel_order_dialog"
  $doc = Get-UiXml
  $editNode = $doc.SelectSingleNode("//node[@class='android.widget.EditText']")
  if ($editNode -and $editNode.bounds -match '\[(\d+),(\d+)\]\[(\d+),(\d+)\]') {
    $ex = [int](([int]$matches[1] + [int]$matches[3]) / 2)
    $ey = [int](([int]$matches[2] + [int]$matches[4]) / 2)
    Tap $ex $ey 500
    & $adb shell input text "Demo%sreschedule"
    Start-Sleep -Milliseconds 500
  }
  Find-And-Tap "Cancel Order" 2000 $true | Out-Null
}
Tap 74 202 1000
$t0 = Add-Segment $sw $t0 "Order Detail & Cancellation" `
  "Opening any order displays itemized pricing, taxes, and status history. Submitted orders can also be cancelled with automatic stock restoration." `
  "Order Detail: View line items, taxes, and cancel submitted orders."

Stop-Rec $rec2 "/sdcard/clip2.mp4" "$docsDir\clip2.mp4"
$globalOffset += [math]::Round($sw.Elapsed.TotalSeconds, 2)

# ==============================================================================
# CLIP 3: Targets, Expenses, Nearby Retailers, Attendance, Leaves, Profile & Theme
# ==============================================================================
Write-Host "=== Recording Clip 3 ==="
$rec3 = Start-Rec "/sdcard/clip3.mp4"
$sw = [System.Diagnostics.Stopwatch]::StartNew()
$t0 = 0.0

# 9. Targets & Performance
Tap 972 2169 1000
Wait-For-Loaded "Targets & Performance" 6000 | Out-Null
Tap 540 674 1200
Wait-For-Loaded "Sales|Orders|Visits|Target|No active target|2026" 8000 | Out-Null
Shot "07_targets"
Tap 74 202 1000

$t0 = Add-Segment $sw $t0 "Targets & Performance" `
  "Targets and Performance tracks monthly sales quotas, achievement percentages, and revenue progress." `
  "Targets & Performance: Track monthly sales quotas and achievement."

# 10. Expense Claims
Tap 540 824 1200
Wait-For-Loaded "New Claim|Fuel|Expense" 8000 | Out-Null
Shot "08_expenses"
if (Find-And-Tap "New Claim" 1200) {
  Wait-For-Loaded "Submit Claim" 5000 | Out-Null
  Shot "08b_new_expense"
  & $adb shell input keyevent 4
  Start-Sleep -Milliseconds 700
}
Tap 74 202 1000
$t0 = Add-Segment $sw $t0 "Expense Claims" `
  "Under Expense Claims, executives submit travel, meal, or fuel reimbursements with receipt photo uploads and approval status tracking." `
  "Expense Claims: Submit field expenses with receipt photos."

# 11. Nearby Retailers
Tap 540 974 1200
Wait-For-Loaded "Lat:|ABC Supermarket|Sri Krishna|No retailers" 8000 | Out-Null
Shot "09_nearby_retailers"
Tap 74 202 1000
$t0 = Add-Segment $sw $t0 "Nearby Retailers" `
  "Nearby Retailers uses device GPS to locate the closest retail outlets and display distance and route context." `
  "Nearby Retailers: GPS-based discovery of nearby outlets."

# 12. Attendance & Corrections
Tap 540 1122 1200
Wait-For-Loaded "Today|Recent Attendance|Completed|Pending" 8000 | Out-Null
Shot "10_attendance"
if (Find-And-Tap "Request Correction" 1200) {
  Wait-For-Loaded "Submit Request" 5000 | Out-Null
  Shot "10b_attendance_correction"
  & $adb shell input keyevent 4
  Start-Sleep -Milliseconds 700
}
Tap 74 202 1000
$t0 = Add-Segment $sw $t0 "Attendance & Corrections" `
  "Attendance History shows daily check-in and check-out logs, total hours worked, and allows submitting attendance correction requests." `
  "Attendance: View daily logs and request punch corrections."

# 13. Leave Requests
Tap 540 1272 1200
Wait-For-Loaded "Apply Leave|Casual|Sick|No leave" 8000 | Out-Null
Shot "11_leaves"
if (Find-And-Tap "Apply Leave" 1200) {
  Wait-For-Loaded "Submit Leave" 5000 | Out-Null
  Shot "11b_apply_leave"
  & $adb shell input keyevent 4
  Start-Sleep -Milliseconds 700
}
Tap 74 202 1000
$t0 = Add-Segment $sw $t0 "Leave Requests" `
  "In Leave Requests, employees can apply for sick, casual, or earned leave and track manager approval status." `
  "Leave Requests: Apply for leave and monitor approval status."

# 14. Profile, Offline Sync & Dark Theme
Wait-For-Loaded "Offline Sync Queue" 6000 | Out-Null
Shot "12_profile"
Tap 861 1443 1000
Tap 540 1654 1200
Shot "12b_dark_theme"
Tap 540 1654 1000
Tap 108 2169 1000
$t0 = Add-Segment $sw $t0 "Profile, Offline Sync & Theme" `
  "Finally, Profile and Settings provides one-tap offline sync, dark theme switching, biometric unlock, and server configuration. Thank you for watching NexSales Field." `
  "Profile & Settings: Offline Sync Queue, Dark Theme & Biometric Unlock."

Stop-Rec $rec3 "/sdcard/clip3.mp4" "$docsDir\clip3.mp4"

# Save timeline JSON
$timeline | ConvertTo-Json -Depth 4 | Set-Content -Path "$docsDir\demo_timeline.json" -Encoding UTF8
Write-Host "ALL 3 CLIPS RECORDED SUCCESSFULLY!"
