const fs = require('fs');
const path = require('path');

const {
  Document,
  Packer,
  Paragraph,
  TextRun,
  HeadingLevel,
  ImageRun,
  AlignmentType,
  BorderStyle,
  Table,
  TableRow,
  TableCell,
  WidthType,
  ShadingType,
  PageBreak,
} = require('../../backend/node_modules/docx');
const { chromium } = require('../../frontend/node_modules/playwright');

const docsDir = __dirname;
const shotsDir = path.join(docsDir, 'screenshots');
const outDocx = path.join(docsDir, 'NexSales_Mobile_User_Manual.docx');
const outPdf = path.join(docsDir, 'NexSales_Mobile_User_Manual.pdf');

const sectionsData = [
  {
    title: '1. Sign In & Server Configuration (Login Screen)',
    screenshot: '00_login.png',
    overview:
      'The Login Screen is the entry point of NexSales Field. It authenticates field sales executives against the enterprise backend using encrypted JWT tokens stored in Android Keystore.',
    layoutBreakdown: [
      'Top Left — Brand Badge: Displays the NexSales Field growth icon.',
      'Top Right — Server Settings Icon (Sliders): Tap to view or change the API Base URL (default: http://10.0.2.2:5000/api/mobile for emulator, or your LAN/production server URL for physical devices).',
      'Employee Code or Email Field: Accepts either your Employee Code (e.g., EMP-2026-001) or corporate email (e.g., rahul.sales@example.com).',
      'Password Field: Masked input with an Eye icon on the right to toggle password visibility.',
      'Sign In Button: Full-width primary blue button. Shows an inline loading spinner while authenticating.',
    ],
    stepByStep: [
      '1. Launch NexSales on your Android device.',
      '2. (Optional) Tap the top-right Sliders icon if connecting to a custom backend IP, enter the URL, and tap Save.',
      '3. Tap "Employee Code or Email" and type your username or email.',
      '4. Tap "Password", enter your password (tap the Eye icon to verify characters if needed).',
      '5. Tap "Sign In" (or press Enter on the keyboard). Invalid credentials display a red error banner at the bottom.',
    ],
  },
  {
    title: '2. Home Dashboard',
    screenshot: '01_dashboard.png',
    overview:
      'The Home Dashboard loads your entire workday summary in a single network call. Pull down anywhere on the screen to refresh live KPIs.',
    layoutBreakdown: [
      'Top App Bar: Shows "NexSales", your full name underneath, and a Notification Bell icon (with a red unread count badge when alerts exist) on the right.',
      'Daily Attendance Card: Displays your current status badge ("Not Checked In", "Checked In", or "Checked Out"), check-in/out timestamps, a primary "Check In" / "Check Out" GPS button, and a "History" button.',
      "Today's Beat Card: Displays your assigned beat name (e.g., Madurai South), a horizontal progress bar, and visited vs. pending retailer counts. Tap anywhere on this card to jump to the Beats tab.",
      "KPI Grid (2×2): Shows Today's Sales (₹ & order count), Monthly Sales (₹ & total orders), Avg Order Value (₹ & pending today), and Active Catalog (total SKUs). Tap any sales card to open Orders, or Active Catalog to open Catalog.",
      'Quick Actions Row(s): Shortcuts to New Order, Retailers, Leaves, Targets, Expenses, and Nearby Retailers.',
      'Bottom Navigation Bar: Persistent 5-tab bar — Home, Beats, Catalog, Orders, and Profile.',
    ],
    stepByStep: [
      '1. At the start of your shift, tap "Check In" on the Daily Attendance card to record your GPS-verified start time.',
      '2. Review your Today’s Beat progress bar and tap the card to begin retailer visits.',
      '3. Tap the Bell icon in the top-right to read notifications and company announcements.',
      '4. Scroll down to Quick Actions to jump directly to New Order, Leaves, Targets, Expenses, or Nearby.',
    ],
  },
  {
    title: '3. Beats & Retailers Directory',
    screenshot: '02_beats.png',
    overview:
      'The Beats tab organizes your assigned route territories and active retail outlets so you can plan visits, check credit limits, and register new stores.',
    layoutBreakdown: [
      'Top App Bar: Title "Beats & Retailers" with a "+ Person" icon on the top-right to register a new retailer.',
      'Beat Filter Chips (Horizontal Scroll): "All Retailers" plus each beat assigned to you (e.g., Indiranagar Commercial Beat, Madurai South). Today’s scheduled beat is auto-selected.',
      'Search Bar: Filter visible retailers in real time by store name, customer code (e.g., RET-001), or street address.',
      'Retailer Cards: Each card shows Store Name, Customer Code & Phone, Street Address, a status badge ("Visited" in green or "Pending" in amber), Credit Available (green), and Due/Outstanding amount.',
    ],
    stepByStep: [
      '1. Tap any Beat chip at the top to filter retailers for that route, or tap "All Retailers" to see all active accounts.',
      '2. Type in the Search bar to locate a specific outlet quickly.',
      '3. Tap any Retailer Card to open Retailer Details for visit check-in or order placement.',
      '4. To onboard a new store, tap the "+ Person" icon in the top-right, fill Store Name, Phone, Address, City, and GST (GPS is captured automatically), and tap "Register Retailer".',
    ],
  },
  {
    title: '4. Retailer Detail & Credit Summary',
    screenshot: '03_retailer_detail.png',
    overview:
      'The Retailer Detail screen provides complete outlet contact info, credit exposure, GPS visit Check-In / Check-Out, and direct order creation.',
    layoutBreakdown: [
      'Header Card: Displays Customer Code, "Visited Today" / "Pending" badge, Store Name, Phone, Email, and full Address.',
      'Credit Summary Card: 3-column breakdown of Credit Limit (blue), Outstanding Due (amber), and Available Credit (green).',
      'Check In Visit Button: Primary full-width action button to start a GPS-verified store visit.',
      'Create Sales Order Button: Outlined full-width button that opens Create Order pre-selected for this retailer.',
    ],
    stepByStep: [
      '1. Verify the retailer’s Available Credit before taking large orders.',
      '2. Upon arriving at the store, tap "Check In Visit" to record your GPS arrival timestamp.',
      '3. Tap "Create Sales Order" to place an order directly for this outlet.',
    ],
  },
  {
    title: '5. Active Retailer Visit (Checked-In State)',
    screenshot: '03b_visit_checkin.png',
    overview:
      'Once you check in at a retail outlet, the visit timer begins and the primary button switches to "Check Out Visit" while displaying your active visit status.',
    layoutBreakdown: [
      'Active Visit Banner: Confirms your GPS check-in timestamp has been logged for this store.',
      'Check Out Visit Button: Highlighted action button to complete the visit, log notes, and record collected payments.',
    ],
    stepByStep: [
      '1. Discuss stock requirements, verify shelf display, and collect any due payments from the retailer.',
      '2. When ready to wrap up the store visit, tap "Check Out Visit".',
    ],
  },
  {
    title: '6. Visit Check-Out, Payment Collection & Store Photo',
    screenshot: '03c_visit_checkout_modal.png',
    overview:
      'The Complete Visit modal captures visit outcomes, cash/UPI payment collections (₹), and optional store proof photos—even when offline.',
    layoutBreakdown: [
      'Visit Summary Input: Text field to record order outcome, shelf feedback, or follow-up notes.',
      'Payment Collected (₹) Field: Numeric input to log cash, cheque, or UPI amount collected during the visit.',
      'Attach Store Photo Button: Opens the device camera/gallery to attach visual proof of the visit.',
      'Complete / Cancel Buttons: Tap "Complete" to submit the visit (or queue it offline if disconnected).',
    ],
    stepByStep: [
      '1. Enter or edit the Visit Summary notes.',
      '2. Enter the Payment Collected (₹) amount if payment was received.',
      '3. (Optional) Tap "Attach Store Photo" to capture a store image.',
      '4. Tap "Complete" to finish the visit and mark the retailer as "Visited" on your beat.',
    ],
  },
  {
    title: '7. Product Catalog & Live Stock',
    screenshot: '04_catalog.png',
    overview:
      'The Catalog tab lets field executives browse active SKUs, verify selling prices, and check live warehouse stock levels before promising delivery to retailers.',
    layoutBreakdown: [
      'Search Bar: Filter products by Product Name or SKU code.',
      'Category Filter Chips: Horizontal chips ("All", "Beverages", "Snacks", etc.) to narrow products by category.',
      'Product Cards: Displays Product Name, SKU & Category, Selling Price (₹), available Stock quantity & unit, and a Stock Status Badge ("In Stock" green, "Low Stock" amber, "Out of Stock" red).',
    ],
    stepByStep: [
      '1. Tap "Catalog" in the bottom navigation bar.',
      '2. Tap a Category chip or type a keyword/SKU in the search box.',
      '3. Pull down to refresh live inventory counts from the backend.',
    ],
  },
  {
    title: '8. Creating a Sales Order (Online & Offline)',
    screenshot: '06_create_order.png',
    overview:
      'The Create Sales Order screen lets you select a retailer, pick products with real-time stock validation, add delivery notes, and submit orders even when offline.',
    layoutBreakdown: [
      'Select Retailer Dropdown: Choose the target retailer (pre-filled if opened from Retailer Detail).',
      'Filter Products Input: Quickly search products by name or SKU.',
      'Product Quantity Rows: Each product row displays name, unit price (₹), available stock, and "− / qty / +" stepper buttons (disabled above available stock).',
      'Bottom Summary Bar: Delivery notes field, live item/unit counter, estimated total (₹), and "Submit Order" button.',
    ],
    stepByStep: [
      '1. Choose the Retailer from the top dropdown.',
      '2. Use the search box to find products and tap "+" to add units to the cart.',
      '3. Optionally enter Delivery Notes at the bottom.',
      '4. Tap "Submit Order". Server-side pricing, taxes, and discounts are applied automatically with an idempotency key, creating the order in "Submitted" status.',
      '5. If offline, the order is saved to the Offline Sync Queue and an amber confirmation banner appears.',
    ],
  },
  {
    title: '9. Sales Orders — All Orders Overview',
    screenshot: '05_orders_all.png',
    overview:
      'The Orders tab lists every sales order placed by you across all lifecycle stages, with quick status filter chips and a "+ New Order" button.',
    layoutBreakdown: [
      'Status Filter Chips: "All", "Submitted", "Confirmed", "Delivered", and "Cancelled".',
      'Order Cards: Shows Order Number (e.g., SO-20261207-00004), color-coded Status Badge, Retailer Name, Order Date, and Grand Total (₹).',
      'Floating Action Button (+ New Order): Bottom-right button to create a new order.',
    ],
    stepByStep: [
      '1. Tap "Orders" in the bottom navigation bar.',
      '2. Keep "All" selected to view your complete order history sorted by newest first.',
      '3. Tap any status chip to filter orders by a specific lifecycle stage.',
    ],
  },
  {
    title: '10. Order Status: Submitted (Awaiting Confirmation)',
    screenshot: '05a_orders_submitted.png',
    overview:
      'Newly placed orders enter the "Submitted" state. Stock is reserved in the warehouse while awaiting back-office/manager confirmation.',
    layoutBreakdown: [
      'Submitted Filter Chip: Highlighted in blue when active.',
      'Submitted Badge (Blue/Amber): Indicates the order has been transmitted to the server and can still be cancelled by the executive if needed.',
    ],
    stepByStep: [
      '1. Tap the "Submitted" filter chip at the top of the Orders screen.',
      '2. Tap any Submitted order card to inspect line items or cancel the order if the retailer requests changes.',
    ],
  },
  {
    title: '11. Order Status: Confirmed (Approved & Stock Reserved)',
    screenshot: '05b_orders_confirmed.png',
    overview:
      'Once approved by operations/sales management, orders move to "Confirmed" status and are queued for warehouse dispatch.',
    layoutBreakdown: [
      'Confirmed Filter Chip: Filters the list to approved orders ready for fulfillment.',
      'Confirmed Badge: Shows that pricing, credit check, and inventory allocation are locked in.',
    ],
    stepByStep: [
      '1. Tap the "Confirmed" filter chip to verify which retailer orders have been approved for dispatch.',
      '2. Tap an order card to view the confirmed quantities and tax breakdown.',
    ],
  },
  {
    title: '12. Order Status: Delivered (Fulfilled)',
    screenshot: '05c_orders_delivered.png',
    overview:
      'Completed deliveries appear under the "Delivered" status once goods have reached the retail outlet.',
    layoutBreakdown: [
      'Delivered Filter Chip: Shows all fulfilled orders.',
      'Delivered Badge (Green): Confirms final delivery and revenue contribution toward monthly targets.',
    ],
    stepByStep: [
      '1. Tap the "Delivered" filter chip to review completed deliveries.',
      '2. Use this view when reconciling retailer payments during follow-up visits.',
    ],
  },
  {
    title: '13. Order Status: Cancelled (Stock Restored)',
    screenshot: '05d_orders_cancelled.png',
    overview:
      'Orders cancelled by the field executive or back-office appear under "Cancelled". Reserved warehouse stock is automatically released.',
    layoutBreakdown: [
      'Cancelled Filter Chip: Scroll the top chip bar right and tap "Cancelled".',
      'Cancelled Badge (Red): Clearly marks voided orders so they are excluded from active dispatch.',
    ],
    stepByStep: [
      '1. Scroll the status chip bar and tap "Cancelled" to audit voided orders.',
      '2. Tap a cancelled order to view the recorded cancellation reason.',
    ],
  },
  {
    title: '14. Order Detail Screen (Line Items & Tax Breakdown)',
    screenshot: '05e_order_detail.png',
    overview:
      'Tapping any order card opens Order Detail, displaying full retailer info, itemized SKUs, tax calculations, delivery notes, and eligible actions.',
    layoutBreakdown: [
      'Header Summary: Order Number, current Status Badge, Retailer Name, and Order Date.',
      'Line Items List: Each SKU with quantity × unit price and line total.',
      'Totals Card: Subtotal, Tax/GST, Discount, and Grand Total (₹).',
      'Cancel Order Button: Displayed at the bottom for Submitted/Draft orders.',
    ],
    stepByStep: [
      '1. Tap any order on the Orders screen to open Order Detail.',
      '2. Scroll down to review every line item, tax amount, and delivery note.',
      '3. If the order is still in Submitted status and needs cancellation, tap "Cancel Order".',
    ],
  },
  {
    title: '15. Cancelling an Order & Inventory Restoration',
    screenshot: '05f_cancel_order_dialog.png',
    overview:
      'When cancelling a Submitted order, NexSales Field requires a cancellation reason and immediately restores reserved stock back to warehouse inventory.',
    layoutBreakdown: [
      'Cancel Order Dialog: Prompts with a mandatory "Cancellation Reason *" text input.',
      'Back / Cancel Order Buttons: "Back" aborts cancellation; red "Cancel Order" submits the cancellation to the server.',
    ],
    stepByStep: [
      '1. On Order Detail, tap "Cancel Order".',
      '2. Enter a clear Cancellation Reason (e.g., "Retailer requested reschedule").',
      '3. Tap the red "Cancel Order" button to confirm. The order moves to "Cancelled" and inventory is restored.',
    ],
  },
  {
    title: '16. Targets & Sales Performance',
    screenshot: '07_targets.png',
    overview:
      'Track your monthly sales quotas and visit goals against actual achievements in real time.',
    layoutBreakdown: [
      'Current Period Header: Displays the active target month (e.g., 2026-12).',
      'Target Progress Cards: Separate cards for Sales Amount (₹), Orders Count, and Retailer Visits, each showing percentage achieved, a progress bar, and "X achieved of Y".',
      'Recent Sales Breakdown: Lists recent period/order totals below the target cards when available.',
    ],
    stepByStep: [
      '1. Open Targets & Performance from Home Quick Actions or Profile.',
      '2. Pull down to recalculate live achievements from your latest orders and completed visits.',
    ],
  },
  {
    title: '17. Expense Claims & Approval Tracking',
    screenshot: '08_expenses.png',
    overview:
      'View all submitted travel, meal, fuel, and accommodation reimbursement claims along with manager approval statuses.',
    layoutBreakdown: [
      'Expense Claim Cards: Shows Category & Amount (₹), Expense Date, Description, and Status Badge (approved, pending, paid, or rejected).',
      'Floating Action Button (+ New Claim): Bottom-right button to submit a new reimbursement claim.',
    ],
    stepByStep: [
      '1. Open Expense Claims from Home Quick Actions or Profile.',
      '2. Review approval statuses or pull down to refresh.',
      '3. Tap "+ New Claim" to submit a new field expense.',
    ],
  },
  {
    title: '18. Submitting a New Expense Claim (+ Receipt Photo)',
    screenshot: '08b_new_expense.png',
    overview:
      'The Submit Expense Claim bottom sheet lets you categorize expenses, enter amounts, and attach receipt photos directly from your phone.',
    layoutBreakdown: [
      'Category Dropdown: Choose Fuel & Travel, Meals, Accommodation, or Other.',
      'Amount (₹) & Description Fields: Enter exact bill amount and business justification.',
      'Attach Receipt Photo Button: Opens device gallery/camera to attach a bill image.',
      'Submit Claim Button: Uploads the receipt and creates the pending claim.',
    ],
    stepByStep: [
      '1. Select the Expense Category.',
      '2. Enter Amount (₹) and Description.',
      '3. (Optional) Tap "Attach Receipt Photo" to attach a bill image.',
      '4. Tap "Submit Claim" to send for approval.',
    ],
  },
  {
    title: '19. Nearby Retailers (GPS Discovery)',
    screenshot: '09_nearby_retailers.png',
    overview:
      'Find active retailers near your current GPS coordinates so you can cover nearby outlets efficiently.',
    layoutBreakdown: [
      'GPS Status Strip: Displays your active Latitude and Longitude coordinates.',
      'Retailer List: Displays nearby outlets with Store Name, Customer Code, Street Address, and "Visited" / "Pending" status badge.',
    ],
    stepByStep: [
      '1. Open Nearby Retailers from Home Quick Actions or Profile.',
      '2. Allow location permission if prompted.',
      '3. Tap any listed retailer to open Retailer Detail and check in for a visit or place an order.',
    ],
  },
  {
    title: '20. Attendance Logs & Daily Hours',
    screenshot: '10_attendance.png',
    overview:
      'Inspect your daily Check-In/Out timestamps, net working hours, and historical attendance statuses.',
    layoutBreakdown: [
      'Top App Bar: Title "Attendance & Logs" and a Calendar-Edit icon on the top-right for Request Correction.',
      'Today Card: Shows status badge ("Completed", "Checked In", or "Pending"), Check In time, Check Out time, and total Hours.',
      'Recent Attendance History: Chronological list of past dates with In/Out times and status badges (present, late, weekly_off, absent).',
    ],
    stepByStep: [
      '1. Open Attendance from Home ("History" button) or Profile ("Attendance & Corrections").',
      '2. Review today’s hours and past attendance records.',
      '3. Tap the top-right Calendar-Edit icon if a missed punch needs correction.',
    ],
  },
  {
    title: '21. Requesting an Attendance Correction',
    screenshot: '10b_attendance_correction.png',
    overview:
      'If you forgot to check in or check out on time, submit a formal Attendance Correction request to your manager.',
    layoutBreakdown: [
      'Requested Check-In & Check-Out Fields: Enter corrected timestamps.',
      'Reason Field: Explain why the punch correction is needed.',
      'Submit Request Button: Sends the correction request for HR/manager review.',
    ],
    stepByStep: [
      '1. Tap the top-right Calendar-Edit icon on the Attendance screen.',
      '2. Enter Requested Check-In, Requested Check-Out, and Reason.',
      '3. Tap "Submit Request".',
    ],
  },
  {
    title: '22. Leave Management & History',
    screenshot: '11_leaves.png',
    overview:
      'View your leave history, track approval statuses, and cancel pending leave requests.',
    layoutBreakdown: [
      'Leave Cards: Shows Leave Type (e.g., Casual Leave), date range (From → To) with total days, Reason, Status Badge (approved, pending, rejected, cancelled), and a "Cancel Request" button on pending items.',
      'Floating Action Button (+ Apply Leave): Opens the Apply for Leave bottom sheet.',
    ],
    stepByStep: [
      '1. Open Leaves from Home Quick Actions or Profile.',
      '2. Review your leave balances and past requests.',
      '3. To withdraw a pending request, tap "Cancel Request" on that card.',
      '4. Tap "+ Apply Leave" to submit a new leave request.',
    ],
  },
  {
    title: '23. Applying for Leave (Date Picker & Half-Day)',
    screenshot: '11b_apply_leave.png',
    overview:
      'The Apply for Leave sheet lets you pick leave type, start/end dates, half-day option, and reason.',
    layoutBreakdown: [
      'Leave Type Dropdown: Casual, Sick, Earned, or Unpaid Leave.',
      'From / To Date Pickers: Interactive calendar pickers.',
      'Half Day Switch: Toggle if applying for a half-day leave.',
      'Reason Input & Submit Leave Button: Requires a brief reason (min 3 characters).',
    ],
    stepByStep: [
      '1. Select Leave Type.',
      '2. Tap "From" and "To" to pick dates, and toggle "Half Day" if needed.',
      '3. Enter a Reason and tap "Submit Leave".',
    ],
  },
  {
    title: '24. Profile, Settings & Offline Sync Queue',
    screenshot: '12_profile.png',
    overview:
      'The Profile tab is your control center for employee details, field modules, offline data synchronization, theme switching, biometric security, and sign out.',
    layoutBreakdown: [
      'Employee Header Card: Avatar initials, Full Name, Employee Code & Designation, Branch name, and an Edit (Pencil) icon.',
      'Field Operations Menu Card: Direct links to Targets & Performance, Expense Claims, Nearby Retailers, Attendance & Corrections, Leave Requests, and Offline Sync Queue (showing pending item count + "Sync Now" button).',
      'Preferences & Security Card: Dark Theme switch, Biometric Unlock switch, Change Password, and API Server Configuration.',
      'Sign Out Button: Red outlined button at the bottom to end your session and clear stored tokens.',
    ],
    stepByStep: [
      '1. Tap the Pencil icon on your profile card to update your Phone, Address, or City.',
      '2. Toggle "Dark Theme" to switch between NexSales Dark Slate and Light Mode.',
      '3. Toggle "Biometric Unlock" to require fingerprint/face verification.',
      '4. When back online after offline work, tap "Sync Now" on Offline Sync Queue to upload queued visits and orders.',
      '5. Tap "Sign Out" at the bottom when logging out.',
    ],
  },
  {
    title: '25. Dark Theme Mode',
    screenshot: '12b_dark_theme.png',
    overview:
      'NexSales Field supports a full Dark Slate theme across all screens to reduce eye strain during early morning or evening fieldwork and save OLED battery.',
    layoutBreakdown: [
      'Dark Slate Surface Palette: Deep navy-slate backgrounds with high-contrast text and vibrant status badges.',
      'Persistent Preference: Saved locally so your theme choice persists across app restarts.',
    ],
    stepByStep: [
      '1. Open Profile & Settings.',
      '2. Toggle the "Dark Theme" switch ON to activate Dark Mode immediately across the entire app.',
    ],
  },
  {
    title: '26. Notifications & Company Announcements',
    screenshot: '13_notifications.png',
    overview:
      'Stay updated on order approvals, target alerts, and company-wide announcements from the Updates screen.',
    layoutBreakdown: [
      'Top App Bar: Title "Updates" and a "Mark all read" action when unread notifications exist.',
      'Tab Bar: Two tabs — "Notifications" (personal alerts) and "Announcements" (company broadcasts).',
      'Notification Cards: Unread items display a highlighted blue bell icon and bold title; tap any item to mark it as read.',
    ],
    stepByStep: [
      '1. Tap the Bell icon on the Home Dashboard.',
      '2. Switch between "Notifications" and "Announcements" tabs.',
      '3. Tap an individual notification to mark it read, or tap "Mark all read" in the top-right.',
      '4. Pull down to refresh new updates.',
    ],
  },
];

function getShotBuffer(filename) {
  if (!filename) return null;
  const p = path.join(shotsDir, filename);
  return fs.existsSync(p) ? fs.readFileSync(p) : null;
}

function getShotBase64(filename) {
  const buf = getShotBuffer(filename);
  return buf ? `data:image/png;base64,${buf.toString('base64')}` : null;
}

async function buildDocx() {
  const children = [
    new Paragraph({
      alignment: AlignmentType.CENTER,
      spacing: { before: 900, after: 180 },
      children: [
        new TextRun({
          text: 'NEXSALES FIELD',
          bold: true,
          size: 54,
          color: '1E3A8A',
          font: 'Calibri',
        }),
      ],
    }),
    new Paragraph({
      alignment: AlignmentType.CENTER,
      spacing: { after: 240 },
      children: [
        new TextRun({
          text: 'Android Mobile Application — Complete Inch-by-Inch User Manual',
          bold: true,
          size: 30,
          color: '334155',
          font: 'Calibri',
        }),
      ],
    }),
    new Paragraph({
      alignment: AlignmentType.CENTER,
      spacing: { after: 500 },
      children: [
        new TextRun({
          text: 'Screen-by-Screen UI Breakdown, Field Guide & Step-by-Step Workflows  •  Version 1.0',
          size: 22,
          color: '64748B',
          font: 'Calibri',
        }),
      ],
    }),
    new Table({
      width: { size: 100, type: WidthType.PERCENTAGE },
      rows: [
        new TableRow({
          children: [
            new TableCell({
              shading: { fill: 'EFF6FF', type: ShadingType.CLEAR },
              borders: {
                top: { style: BorderStyle.SINGLE, size: 6, color: '3B82F6' },
                bottom: { style: BorderStyle.SINGLE, size: 6, color: '3B82F6' },
                left: { style: BorderStyle.SINGLE, size: 6, color: '3B82F6' },
                right: { style: BorderStyle.SINGLE, size: 6, color: '3B82F6' },
              },
              children: [
                new Paragraph({
                  spacing: { before: 140, after: 140 },
                  indent: { left: 160, right: 160 },
                  children: [
                    new TextRun({
                      text: 'Demo Account: ',
                      bold: true,
                      size: 22,
                      color: '1E3A8A',
                      font: 'Calibri',
                    }),
                    new TextRun({
                      text: 'rahul.sales@example.com (or EMP-2026-001)   |   Password: Employee123!',
                      size: 22,
                      color: '0F172A',
                      font: 'Calibri',
                    }),
                  ],
                }),
              ],
            }),
          ],
        }),
      ],
    }),
    new Paragraph({ children: [new PageBreak()] }),
  ];

  for (let idx = 0; idx < sectionsData.length; idx++) {
    const sec = sectionsData[idx];
    children.push(
      new Paragraph({
        heading: HeadingLevel.HEADING_1,
        spacing: { before: 240, after: 100 },
        children: [
          new TextRun({
            text: sec.title,
            bold: true,
            size: 28,
            color: '1E3A8A',
            font: 'Calibri',
          }),
        ],
      }),
      new Paragraph({
        spacing: { after: 120 },
        children: [
          new TextRun({
            text: sec.overview,
            size: 22,
            color: '334155',
            font: 'Calibri',
          }),
        ],
      }),
      new Paragraph({
        spacing: { before: 80, after: 60 },
        children: [
          new TextRun({
            text: 'Screen Layout & UI Elements (Top to Bottom):',
            bold: true,
            size: 22,
            color: '0F172A',
            font: 'Calibri',
          }),
        ],
      })
    );

    for (const item of sec.layoutBreakdown) {
      children.push(
        new Paragraph({
          bullet: { level: 0 },
          spacing: { after: 50 },
          children: [
            new TextRun({
              text: item,
              size: 21,
              color: '1E293B',
              font: 'Calibri',
            }),
          ],
        })
      );
    }

    children.push(
      new Paragraph({
        spacing: { before: 100, after: 60 },
        children: [
          new TextRun({
            text: 'Step-by-Step User Instructions:',
            bold: true,
            size: 22,
            color: '0F172A',
            font: 'Calibri',
          }),
        ],
      })
    );

    for (const step of sec.stepByStep) {
      children.push(
        new Paragraph({
          spacing: { after: 50 },
          indent: { left: 220 },
          children: [
            new TextRun({
              text: step,
              size: 21,
              color: '334155',
              font: 'Calibri',
            }),
          ],
        })
      );
    }

    const buf = getShotBuffer(sec.screenshot);
    if (buf) {
      children.push(
        new Paragraph({
          alignment: AlignmentType.CENTER,
          spacing: { before: 140, after: 140 },
          children: [
            new ImageRun({
              data: buf,
              transformation: { width: 215, height: 477 },
            }),
          ],
        })
      );
    }

    if (idx < sectionsData.length - 1) {
      children.push(new Paragraph({ children: [new PageBreak()] }));
    }
  }

  const doc = new Document({
    sections: [{ properties: {}, children }],
  });

  const buffer = await Packer.toBuffer(doc);
  fs.writeFileSync(outDocx, buffer);
  console.log('Generated DOCX:', outDocx);
}

async function buildPdf() {
  const sectionsHtml = sectionsData
    .map((sec) => {
      const b64 = getShotBase64(sec.screenshot);
      const layoutHtml = sec.layoutBreakdown.map((b) => `<li>${b}</li>`).join('');
      const stepsHtml = sec.stepByStep.map((s) => `<p class="step">${s}</p>`).join('');
      const imgHtml = b64
        ? `<div class="shot-wrap"><img src="${b64}" alt="${sec.title}" /></div>`
        : '';
      return `
        <section class="page-sec">
          <h2>${sec.title}</h2>
          <p class="overview">${sec.overview}</p>
          <div class="grid">
            <div class="text-col">
              <h3>Screen Layout &amp; UI Elements (Top to Bottom)</h3>
              <ul>${layoutHtml}</ul>
              <h3>Step-by-Step User Instructions</h3>
              ${stepsHtml}
            </div>
            ${imgHtml}
          </div>
        </section>
      `;
    })
    .join('');

  const html = `<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8" />
<style>
  @page { size: A4; margin: 16mm 14mm; }
  body { font-family: 'Segoe UI', Arial, sans-serif; color: #0f172a; margin: 0; }
  .cover { text-align: center; padding: 100px 24px 60px; page-break-after: always; }
  .cover h1 { font-size: 36px; color: #1e3a8a; margin: 0 0 10px; }
  .cover .sub { font-size: 18px; color: #334155; font-weight: 600; margin-bottom: 12px; }
  .cover .desc { font-size: 13px; color: #64748b; margin-bottom: 36px; }
  .cred { display: inline-block; background: #eff6ff; border: 1px solid #3b82f6; border-radius: 8px; padding: 14px 22px; font-size: 13px; color: #1e3a8a; }
  .page-sec { page-break-after: always; }
  .page-sec:last-child { page-break-after: auto; }
  h2 { font-size: 18px; color: #1e3a8a; border-bottom: 2px solid #e2e8f0; padding-bottom: 6px; margin: 0 0 10px; }
  .overview { font-size: 12.5px; line-height: 1.5; color: #334155; margin: 0 0 14px; }
  .grid { display: flex; gap: 20px; align-items: flex-start; }
  .text-col { flex: 1; }
  h3 { font-size: 13px; color: #0f172a; margin: 10px 0 6px; }
  ul { margin: 0 0 10px; padding-left: 18px; font-size: 11.5px; line-height: 1.48; color: #1e293b; }
  li { margin-bottom: 4px; }
  .step { font-size: 11.5px; line-height: 1.48; color: #334155; margin: 0 0 4px; }
  .shot-wrap { width: 190px; flex-shrink: 0; text-align: center; }
  .shot-wrap img { width: 190px; border-radius: 12px; border: 1px solid #cbd5e1; }
</style>
</head>
<body>
  <div class="cover">
    <h1>NEXSALES FIELD</h1>
    <div class="sub">Android Mobile Application — Complete Inch-by-Inch User Manual</div>
    <div class="desc">Screen-by-Screen UI Breakdown, Field Guide &amp; Step-by-Step Workflows • Version 1.0</div>
    <div class="cred">
      <strong>Demo Account:</strong> rahul.sales@example.com (or EMP-2026-001) &nbsp;|&nbsp; <strong>Password:</strong> Employee123!
    </div>
  </div>
  ${sectionsHtml}
</body>
</html>`;

  const browser = await chromium.launch({ headless: true });
  try {
    const page = await browser.newPage();
    await page.setContent(html, { waitUntil: 'load' });
    await page.pdf({ path: outPdf, format: 'A4', printBackground: true });
    console.log('Generated PDF:', outPdf);
  } finally {
    await browser.close();
  }
}

(async () => {
  await buildDocx();
  await buildPdf();
})();
