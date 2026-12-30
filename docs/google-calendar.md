# Link Google Calendar

[En español](google-calendar.es.md)

With this, the calendar of the shell shows your events and birthdays, reminds you of them, and lets you add, edit and delete events, which also change on your
phone. It takes about 15 minutes, it is free and it needs no card.

## What you are going to do, and why

Google does not let just any program read a calendar. It asks for two things:

- **A key**, which tells what program is at the door. The shell does not bring one: each person makes their own in Google Cloud, the site of Google for
  those who make programs. That is why you will see words such as "project" or "developer": for Google, the developer of the app is you.
- **A permission**, which you give by signing in with the browser. The shell never sees your password: Google hands it a pass that only works for the calendar.

The key is made once. The names of the buttons may differ a little, as Google often changes its site.

## Before you start

- Use the **same account** as the calendar of your phone, in every step. With several in the browser, check which one is at the top right.
- Turn on **2-Step Verification** at <https://myaccount.google.com/signinoptions/twosv>. Google Cloud does not let you in without it. It takes a few minutes
  to apply.
- Google Cloud offers a free trial with $300 of credit. **Ignore it**: it is for paid services.

## Make the key

In the shell: press the clock → **Link Google Calendar**. The steps of that page open the same addresses as these. The chosen project is at the top, next to
the Google Cloud logo: from step 2 on, it always has to be yours.

### 1. Create a project

<https://console.cloud.google.com/projectcreate>

It is the folder where the rest is kept. Type any name, such as `Shell Calendar`, and press **Create**.

### 2. Turn on the calendar

<https://console.cloud.google.com/apis/library/calendar-json.googleapis.com>

Press **Enable**. Your project can now talk to Google Calendar.

### 3. Fill in the application

<https://console.cloud.google.com/auth/overview>

Press **Get started** and fill in:

1. **App Information**: a name and your email.
2. **Audience**: **External**. "Internal" is only for organizations. "External" does not give anybody access to your calendar.
3. **Contact Information**: your email.
4. **Finish**: accept the policy and press **Create**.

### 4. Add yourself as a test user

<https://console.cloud.google.com/auth/audience>

The app starts "in testing", and only those on its list get in: having made it is not enough.

1. Under **Test users**, press **Add users**.
2. Type your email, press Enter and then **Save**.
3. Check that your email is in the table and that it says **1 user**.

### 5. Create the key

<https://console.cloud.google.com/auth/clients>

1. Press **Create client**.
2. As the type, choose **Desktop app**. The others do not work.
3. Press **Create** and, in the window that opens, **Download JSON**. Do it right then: it may not be possible later.

You get a file that starts with `client_secret`. Do not share it or paste it anywhere.

## Link

1. In the shell: clock → **Link Google Calendar** → **Link**. The shell moves the key from your downloads to a private folder and opens the browser.
2. Choose your account.
3. Google will say that it **hasn't verified this app**. That is normal, because it is yours. Press **Continue**; if it is not there, it is under
   **Advanced**, as **Go to Shell Calendar (unsafe)**.
4. Mark **both boxes** and continue: see and edit events, and see the list of your calendars. The shell asks for nothing else.
5. When the page says that you can close it, open the clock: your events are there.

Which calendars are shown, and whether there are reminders, is chosen in Settings → Google Calendar.

## For it not to expire every 7 days

While the app is in testing, Google takes the permission back after 7 days. The shell says so and keeps the last events: press **Link again** and repeat only
the "Link" part. The key is still good.

Not to repeat it, the app has to be published, and Google requires a public home page and privacy policy, even if the app is only for you. They are already
written: you copy them with a fork, for free, and they work without changing anything. Only your GitHub user will be seen.

1. At <https://github.com/Gitnameb/shell-calendar>, press **Fork**.
2. In your copy: **Settings** → **Pages** → **Deploy from a branch** → `main`, `/ (root)` → **Save**. In a few minutes
   `https://YOUR-USER.github.io/shell-calendar/` opens.
3. At <https://console.cloud.google.com/auth/branding>, with your project chosen, fill in and press **Save**:
   - App name: `Shell Calendar`, as in the pages.
   - Application home page: `https://YOUR-USER.github.io/shell-calendar/`
   - Privacy policy: `https://YOUR-USER.github.io/shell-calendar/privacy.html`
   - Authorized domains: `YOUR-USER.github.io`, without `https://`.
   - Developer contact: your email.
   - The logo and the terms of service, empty. A logo would require a verification.
4. At <https://console.cloud.google.com/auth/audience>, press **Publish app** and confirm. It has to say **In production**.
5. In the shell, **Unlink** and **Link** again: the previous permission would still expire.

Google says that the app "will be available to any user". Nobody sees your calendar because of that: each person can only give permission over their own
account, and they would need your key. There is no need to submit it for verification either: [those for personal use are
exempt](https://support.google.com/cloud/answer/13464323). In return, the notice that Google hasn't verified it still shows when linking; check that the email it
names is yours.

The permission also ends if it is not used for 6 months, or if you take it back from your account.

## If something fails

| What it says | What to do |
| --- | --- |
| Access to Google Cloud is blocked | Turn on 2-Step Verification, wait a few minutes and reload. |
| "Error 403: access_denied", the app "has not completed the Google verification process" | Your email is not among the test users: step 4. |
| "To publish your app, you must complete the configuration" | The pages are missing: "For it not to expire every 7 days". To try it, step 4 is enough. |
| "Missing domain…" | Add it to **Authorized domains**, on the same page. |
| The key is not in your downloads | Download it again in step 5, with the name it comes with, to your downloads folder. |
| That key does not work | It is not of the type Desktop app. Press **Use another key** and repeat step 5. |
| A permission is missing | Link again and mark both boxes. |
| The calendar is not on yet | Do step 2 in the same project and wait a few minutes. |
| A new event from the phone does not show | It updates every 15 minutes. Not to wait: Settings → Google Calendar → **Update now**. |

## What an event can have

Title, start and end, whole days, repetitions, reminders (up to 5, as a notice or by email), place, description, color, calendar, busy or available, privacy, time
zone and Google Meet. A birthday only has its name, date, color and reminders: Google does not allow more.

- With **Starts** or **Ends** chosen, press the day in the month.
- When changing or deleting what repeats, it asks which days: only that one, that one and those after it, or all of them. From a day on, days that were changed one by one go
  back to be like the others.
- The guests, the attached files and the tasks are changed in Google. What an event has there is kept.

## Where everything is, and how to remove it

The key, the permission and a copy of the events are in `~/.local/share/umbriel-edit/calendar`, which only your user can read. The shell talks to Google
directly, with nobody in between.

**Unlink**, in Settings → Google Calendar, gives the permission back and deletes the copy; your events stay in your account. You can also take it back at
<https://myaccount.google.com/connections>. To delete the key too, unlink, press **Use another key** and delete the project in Google Cloud.
