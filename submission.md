# Comprehensive Application Walkthrough: UNIDO AfricaRice Quality Assessment

This document provides a complete, step-by-step description of the user journey, detailing every screen, feature, and interaction from the very first launch to the final data export.

---

## 1. First Launch & Onboarding (Profile Creation)
**What the screen displays:**
When the user opens the application for the very first time, they are greeted with a Welcome Screen featuring the AfricaRice and UNIDO branding. A mandatory **Disclaimer Dialog** appears immediately.
- **Disclaimer Content:** Clearly states that the application provides *indicative, field-level quality assessments* based on AI and computer vision. It explicitly mentions that it does *not* replace official laboratory analysis or food safety certification.
- **Action:** The user must tap **"Accept & Continue"** to proceed.

**Profile Setup Screen:**
- **Content:** A form to create a local user profile. This ensures all analysis data is tied to a specific user context while keeping data 100% offline and secure on the device.
- **Fields:**
  - **Full Name** (Text Input)
  - **Username** (Text Input)
  - **Role** (Dropdown Selection: e.g., Farmer, Rice Trader, Miller, Aggregator, Researcher)
  - **Organization** (Optional Text Input)
- **Action:** The user fills in their details and taps the **"Create Profile"** button. The app saves this locally and transitions to the Main Shell.

---

## 2. Main Navigation Shell
**What it is:**
The core navigation framework of the app. It features a bottom navigation bar with four distinct icons: **Home**, **History**, **Profile**, and **Help**. The user can tap these icons at any time to switch seamlessly between the primary screens.

---

## 3. The Home Screen
**What the screen displays:**
- **Header:** Personalized greeting (e.g., "Hello, [Name]!") and a summary subtitle.
- **Action Card (Hero Section):** A large, prominent card titled "New Quality Analysis".
- **Start Button:** A large "Start New Analysis" button.
- **Recent Activity:** A quick preview list of the 3 most recent analyses with their dates and baseline grades.

**What the user does:**
The user taps the **"Start New Analysis"** button to proceed to the Capture Screen.

---

## 4. The Image Capture Screen
**What the screen displays (Before Capture):**
- **Instructions Overlay:** Best practice tips for taking a good photo (e.g., "Spread grains in a single layer", "Ensure good lighting", "Use a blue background for best contrast").
- **Action Buttons:**
  - **Take Photo:** Opens the device's native camera.
  - **Choose from Gallery:** Opens the system file picker to select an existing image.

**What the user does:**
The user taps "Choose from Gallery", selects an image of their rice sample, and confirms the selection.

**Post-Capture Validation & Preparation:**
- **Image Preview:** The selected image is displayed on the screen.
- **Rice Type Selector:** Choice Chips appear below the image allowing the user to specify the type of rice they are about to analyze:
  - **White** (Default)
  - **Brown**
  - **Paddy**
  *(Note: The AI engine automatically adapts its confidence thresholds and zeroes out irrelevant metrics based on this selection—e.g., chalkiness is ignored for Paddy rice).*
- **Quality Checks:** The app instantly runs a fast, lightweight validation algorithm to check for:
  - **Brightness:** Warns if the image is too dark or overexposed to prevent poor AI results.
  - **Resolution:** Checks if the image meets the minimum required dimensions.
- **Action:** A prominent **"Analyze"** button appears below the preview.

**The Inference Process (Real-time Feedback):**
When the user taps "Analyze", the app does NOT freeze. Instead, it displays a **Linear Progress Bar** with dynamic status updates showing exactly what the AI is computing:
1. *Initializing AI model...*
2. *Reading image data...*
3. *Tiling sample for analysis...* (The app algorithmically splits the image into a 6x8 or 8x6 grid depending on the aspect ratio to preserve grain proportions perfectly).
4. *Processing rice grains (X/N)...* (The TFLite model runs fast inferences on each image tile sequentially in the background).
5. *Finalizing report...*

Once the progress bar reaches 100%, the app automatically navigates to the Results Screen.

---

## 5. The Results Screen (Detailed Analysis)
**What the screen displays:**
This is the most feature-rich screen, presenting the AfricaRice standard classifications and the exact 15 raw outputs calculated by the AI.

- **Hero Summary Card:**
  - A color-coded gradient card (Green for Excellent, Amber for Acceptable, Red for Needs Attention).
  - Displays the high-level **Milling Grade** (e.g., "Premium", "Grade 1", "Grade 2", "Grade 3", "Below Grade 3") calculated strictly from the percentage of broken grains.

- **"At a Glance" Chips:** 
  - **Shape:** Bold, Medium, or Slender.
  - **Length:** Long, Medium, Short, or Mixed.
  - **Chalky:** Not Chalky or Chalky.
  - **Consistency:** Consistent or Mixed.

- **Quick Results Grid:** Four clean dashboard tiles showing:
  - Total Grains (Count)
  - Broken (%)
  - Chalky (%)
  - L/W Ratio (Average Length/Width)

- **Quality Alerts (Warnings Section):**
  - A yellow alert box only appears if certain defect thresholds are breached.
  - Examples: "High damaged/defective grains (12.5% black)" or "Possible fermented grains (15% yellow)".

- **"Detailed Metrics" Accordion (The 15 Raw Outputs):**
  An expandable section that reveals the exact granular outputs strictly returning the data the model predicted. It is categorized into 4 required sections:
  1. **Grain count and structure:** Total Grains, Broken Grains, Long Grains (Count & %), Medium Grains (Count & %).
  2. **Grain colour composition:** Exact counts and percentages for Black, Chalky, Red, Yellow, and Green grains.
  3. **Kernel shape:** Average Length (mm), Average Width (mm), and Length/Width Ratio.
  4. **Colour profile (CIELAB):** Precise L (Lightness), a (Green-Red), and b (Blue-Yellow) values.

- **Image Preview & Metadata:**
  - A 16:9 thumbnail preview of the processed image.
  - Metadata includes Analysis Date, GPS Location Coordinates (if enabled), and Model Version.

**What the user can do:**
- **Professional PDF Export Engine:** Tap the **Share PDF** button to instantly generate an institutional-grade, laboratory-style PDF report. The PDF includes:
    - Institutional header and formatting.
    - The high-resolution captured image.
    - All 15 scientific output parameters nicely tabulated.
    - GPS geolocation data.
    - This PDF can be easily printed, shared via WhatsApp, or submitted directly to certification boards.
- Tap the **Share Text** icon to quickly copy or send a fast text-based summary.
- Scroll down to tap **"New Analysis"** to start over, or **"Back to Home"**.

---

## 6. The History Screen & Smart Batch Processing
**What the screen displays:**
- Accessible from the bottom navigation bar.
- A scrolling list of all past analyses saved in the local SQLite database.
- Each list item acts as a summary card showing the thumbnail, Date, Time, Milling Grade, and Total Grains.
- **Action Buttons:** A dynamic top bar with options for **"Export All (CSV)"** and **"Batch Analysis"**.

**What the user can do:**
- **Smart Batch Average:** Select multiple past analyses of the same rice batch to calculate an aggregated average report. This is critical for bulk commercial quality assessment.
- **View Past Results:** Tapping any card re-opens the comprehensive **Results Screen** for that specific session.
- **Delete:** Swiping left or right on a card prompts a confirmation dialog to permanently delete the record from the device.
- **Mass Export:** Tapping the "Export All (CSV)" button securely generates a highly detailed `.csv` spreadsheet containing the 15 raw outputs, GPS coordinates, and grading metadata for *every* analysis.

---

## 7. The Profile Screen & Localization
**What the screen displays:**
- The user's personalized Avatar (initials), Name, Username, Role, and Organization.
- **App Settings:**
  - **Bilingual Interface (English / French):** A language toggle to switch the entire application interface between English and French. This localized support is crucial for cross-border usability across West Africa (e.g., Senegal, Côte d'Ivoire, Nigeria, Ghana).
  - **Enable GPS Tracking Switch:** Allows the user to toggle whether future analyses will capture their current latitude and longitude. Turning this on prompts for standard OS location permissions.
- **Statistics:** Shows the total number of offline analyses performed by the user to date.

**What the user can do:**
- Update their personal details via text fields.
- Toggle between French and English instantly.
- Toggle GPS permissions on or off based on privacy preferences.

---

## 8. The App Info / Help Screen
**What the screen displays:**
A comprehensive digital manual and transparency report explaining how the tool grades the rice.
- **Model Information:** Details about the local TensorFlow Lite AI engine running the inference offline.
- **Quality Metrics Dictionary:** A clear breakdown explaining how the grades are calculated based on AfricaRice standards (e.g., "Premium: <5% broken", "Bold: LWR < 2.1").
- **How to Use Guide:** A 6-step text guide reminding users of best practices (lighting, blue background, spreading grains in a single layer).
- **Credits & Disclaimer:** Formal acknowledgment of UNIDO, AfricaRice, and Zindi, along with the legal/usage disclaimer. 

**What the user can do:**
- Scroll and read the documentation to deeply understand the scientific basis of the grades, ratios, and outputs provided by the app.

---
*This application operates entirely offline (except for when sharing files externally), preserving data sovereignty for the user while delivering state-of-the-art AI inference directly on mobile devices.*
