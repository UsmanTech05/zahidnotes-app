# Privacy Policy — ZahidNotes (DRAFT, for review before publishing)

**App:** ZahidNotes — official mobile app of zahidnotes.com
**Package:** com.zahidnotes.app · **Version:** 1.0.0
**Effective date:** 17 November 2026
**Publish as:** a WordPress page at https://zahidnotes.com/privacy-policy/
(the app already links to this exact URL in `lib/services/app_config.dart` — `AppLinks.privacyPolicy`)

> DRAFT — Muhammad to check the contact email in the last section, then
> publish as-is. Nothing below was published or added to the website yet.

---

## Privacy Policy for ZahidNotes

ZahidNotes is the official mobile app of zahidnotes.com, providing free
study material — Notes, Test Papers, MCQs, Online Tests, Pairing Schemes,
Guess Papers, Text Books and Smart Syllabus (ALP) — for 9th Class, 10th
Class, 1st Year and 2nd Year students in Pakistan.

### 1. Information we collect

**We do not ask you to create an account, sign in, or give us your name,
email address, phone number or location.** The app itself does not collect
personal information directly from you.

### 2. Information stored on your device only

If you use Favourites (❤️) or Downloads (offline reading), the app saves
those choices and the saved posts **only on your own phone** (local
storage). This data is not sent to us and we cannot see it. Clearing the
app's data or uninstalling the app deletes it.

### 3. Content from our website

The app fetches study content live from zahidnotes.com through the
WordPress REST API (https://zahidnotes.com/wp-json/wp/v2/). When you open
a post, PDF or quiz, your device connects to zahidnotes.com (and, for
quizzes, to the quiz pages on the website) just as a web browser would.
The website's own privacy practices apply to that connection.

### 4. Advertising (Google AdMob)

The app shows ads provided by Google AdMob (banner ads at the bottom of
list screens and occasional full-screen ads when changing sections; ads
never cover quiz buttons or study content). Google and its partners may
collect and use device information, such as your device advertising ID,
to show ads. You can reset or limit ad personalisation in your phone's
settings (Settings → Google → Ads, or Settings → Privacy → Ads).
Learn more: https://policies.google.com/privacy

### 5. Children's privacy

The app is an educational app for school and college students. It does
not knowingly collect personal information from children. If you are a
parent or teacher and believe the app has collected information about a
child, please contact us and we will remove it.

### 6. Data security and retention

Because the app keeps no account and sends no personal data to our
servers, there is no personal data for us to retain or share. Content
you save offline stays on your device until you delete it.

### 7. Changes to this policy

We may update this policy when the app changes (for example, if we add
accounts or push notifications). The updated policy will be posted on
this page with a new effective date.

### 8. Contact us

If you have any questions about this policy or the app, contact us at:
**[contact email — Muhammad to fill in before publishing]**
Website: https://zahidnotes.com

---

## Notes for Muhammad (not part of the published page)

- This draft matches what the code actually does (checked 17 Nov 2026):
  only permissions are INTERNET and ACCESS_NETWORK_STATE
  (`android/app/src/main/AndroidManifest.xml`); favourites/downloads use
  on-device SharedPreferences only (`lib/services/storage_service.dart`);
  no login, no account, no name/email/phone/location collected by the app.
- AdMob section is written for the real AdMob IDs. The code currently
  still has Google's official TEST IDs (`lib/services/ads_service.dart`) —
  replace those with your real AdMob IDs before the Play Store release,
  or ads will earn nothing.
- Play Store requires this exact URL to be live before the app can be
  submitted: https://zahidnotes.com/privacy-policy/
