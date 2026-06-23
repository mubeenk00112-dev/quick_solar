# Quick Solar - Project Architecture & Technical Documentation

Yeh document Quick Solar project ki poori technical details, logic flow aur architecture ko explain karta hai. Ise as a reference guide use kiya ja sakta hai.

## 1. Core Technology Stack
Quick Solar ek modern Flutter application hai jo highly scalable aur production-ready tools ka istemal karti hai:
- **Framework**: Flutter (Dart)
- **Architecture Pattern**: Feature-Driven Architecture (Har feature alag module me hai).
- **State Management**: Riverpod (`flutter_riverpod`). Yeh app ke UI aur data ko sync me rakhta hai bina performance lose kiye.
- **Routing**: GoRouter (`go_router`). Ye deep linking aur secure navigation (like redirecting unauthenticated users) ke liye use hota hai.
- **Backend/Database**: Firebase Suite
  - **Firebase Auth**: User login (Email/Password, waghera).
  - **Cloud Firestore**: Real-time NoSQL database.
  - **Firebase Storage / Cloudinary**: Profile pictures aur solar product images upload karne ke liye.
- **UI & Design**:
  - `flutter_screenutil`: Taake app har screen (mobile, tablet) par theek nazar aaye.
  - `google_fonts`: Modern typography (e.g., Inter, Poppins).
  - **Glassmorphism**: UI me frosted glass aur premium gradient effects.

---

## 2. Folder Structure & Architecture
Project ka sara code `lib/` directory me do main hisson me taqseem (divided) hai: `core` aur `features`.

### A. `core/` (Common Utilities)
Yahan wo files hoti hain jo poori app me kahin bhi use ho sakti hain:
- **`theme/`**: App ke colors (Deep Solar Blue, Energy Orange) aur text styles.
- **`routing/`**: `app_router.dart` jisme GoRouter ka setup hai. Isme logic likhi hai ke agar user logged in nahi hai toh usko kis page par bhejna hai.
- **`widgets/`**: Reusable components jaise `MainScaffold` (jisme floating bottom navigation bar hai), custom buttons, aur text fields.
- **`utils/`**: Helper functions jaise date formatting ya input validation.

### B. `features/` (Main App Modules)
Har folder apne aap me ek mukammal feature hai, jisme uski UI, Data (API/Firebase calls), aur Domain (Logic) hoti hai.

#### 1. `auth` (Authentication & User Roles)
- **Logic**: Yahan user login/signup hota hai. App me **3 tarah ke roles** hain:
  1. **Client**: Jo solar system lagwana chahta hai.
  2. **Vendor**: Jo solar panels aur equipment bechta hai.
  3. **Service Provider / Technician**: Jo installation aur maintenance ki services deta hai.
- **Data (`user_model.dart`)**: Firestore me user ka data save aur fetch karta hai. Role ke hisaab se app ka dashboard change ho jata hai.

#### 2. `calculator` (Solar Estimator)
- **Logic**: Client apne ghar ki appliances (jaise AC, TV, Fans) aur unki quantity/watts enter karta hai.
- App background me calculate karti hai ke rozana kitni electricity (kWh) use ho rahi hai.
- Phir app batati hai ke kitne kW ka solar system lagega, kitni batteries chahiye aur kitne panels lagane padenge.

#### 3. `marketplace` (Products Showcase)
- **Logic**: Vendors apni solar products (Panels, Inverters, Batteries) add karte hain.
- Clients aakar products ko dekh sakte hain aur vendor ko quotation ke liye request bhej sakte hain.
- Isme Firestore se `products` collection ko fetch karke ek list/grid ki soorat me dikhaya jata hai.

#### 4. `quotation` (Bidding & Quotes System)
- **Workflow / Logic**:
  1. Client kisi product ya service ke liye "Request" bhejta hai.
  2. Vendor us request ko dekhta hai aur us par ek **Quotation (Bid)** bhejta hai (jis mein items, price, tax, discount shamil hote hain).
  3. Quotation ka ek lifecycle hota hai (Status: `pending` -> `accepted` ya `rejected`).
  4. App me `pdf` package ka use karke is quotation ki ek **professional PDF file** generate ki jati hai jo client download kar sakta hai.
- **File Reference**: `quotation_entity.dart` me `QuotationItem` aur `QuotationStatus` handle hote hain.

#### 5. `requests` (Service Management)
- **Logic**: Agar kisi client ka solar system kharab ho jaye ya service chahiye, toh wo ek ticket (request) banata hai.
- Yeh requests Service Providers (Technicians) ko dikhai deti hain, aur wo contact karke issue resolve karte hain.

#### 6. `profile` & `service_provider`
- **Logic**: User ki settings aur details. Service providers ke liye ek alag dashboard hai jahan wo apni "services offered", "experience", aur "rating" maintain kar sakte hain. Image picker se photo select karke Cloudinary ya Firebase par upload ki jati hai.

---

## 3. Data Flow (Riverpod Pattern)
Aapki app me data flow is tarah hota hai:
1. **UI Layer (`presentation/pages/`)**: User interface, jahan data display hota hai. Yeh direct database se baat nahi karta.
2. **Controller/Notifier Layer (`logic/` or `providers/`)**: Jab user button press karta hai (e.g., "Submit Quote"), toh UI Riverpod ke controller ko call karta hai. Controller loading state handle karta hai.
3. **Repository Layer (`data/repositories/`)**: Controller repository ko data bhejta hai. Repository actual me Firebase Firestore se communicate karti hai (data save/fetch).
4. **Entities & Models**: Data ko objects me map karne ke liye models (`fromFirestore`, `toFirestore`) use hote hain.

## 4. Key Best Practices Used in Your Project
1. **Separation of Concerns**: UI aur logic mix nahi hain.
2. **Security**: Firebase rules aur GoRouter redirects ke zariye roles restrict kiye gaye hain. Ek Client vendor ka dashboard nahi dekh sakta.
3. **Performance**: `CachedNetworkImage` use kiya gaya hai taake online images (solar panels/profiles) jaldi load hon aur memory bache.
4. **UX/UI**: "Floating Liquid Glass" navigation bar aur smooth animations add ki gayi hain jo app ko premium look deti hain.

---
**How to Save as PDF**:
Aap apne code editor (jaise VS Code) mein is Markdown file ko kisi bhi "Markdown to PDF" extension ke zariye asani se ek professional PDF document mein convert karke print ya save kar sakte hain.
