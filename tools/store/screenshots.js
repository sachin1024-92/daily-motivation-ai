// Takes the store screenshots from a web build of the app.
// Run through tools/store/make_screenshots.sh, which builds and serves the app:
//
//   node tools/store/screenshots.js <app url> <output directory>
//
// The app draws itself on a canvas, so the script clicks by position. The
// positions assume the 360x720 window below and the four-tab bottom bar.
const { chromium } = require('playwright');

const [base, out] = process.argv.slice(2);
if (!base || !out) {
  console.error('usage: screenshots.js <app url> <output directory>');
  process.exit(2);
}

const WIDTH = 360;
const HEIGHT = 720; // x3 = 1080x2160, the tallest shape Google Play accepts
const TABS = ['home', 'habits', 'focus', 'coach'];

// Sample data: [title, description, streak, done today]
const HABITS = {
  en: [
    ['Morning walk', '20 minutes outside', 12, true],
    ['Read 10 pages', 'Before bed', 7, true],
    ['Drink 8 glasses of water', '', 21, true],
    ['Practice coding', 'One small problem', 4, false],
  ],
  hi: [
    ['सुबह की सैर', '20 मिनट बाहर', 12, true],
    ['10 पन्ने पढ़ना', 'सोने से पहले', 7, true],
    ['8 गिलास पानी', '', 21, true],
    ['कोडिंग का अभ्यास', 'एक छोटा सवाल', 4, false],
  ],
};
const QUESTION = {
  en: 'How do I keep my reading habit going?',
  hi: 'पढ़ने की आदत कैसे बनाए रखूँ?',
};

(async () => {
  const browser = await chromium.launch();
  for (const lang of Object.keys(HABITS)) {
    const context = await browser.newContext({
      viewport: { width: WIDTH, height: HEIGHT },
      deviceScaleFactor: 3,
    });
    // The app keeps its data in the browser's local storage, each value
    // JSON-encoded under a "flutter." prefix.
    await context.addInitScript(([lang, rows]) => {
      const pad = (n) => String(n).padStart(2, '0');
      const key = (d) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
      const today = new Date();
      const yesterday = new Date(today.getFullYear(), today.getMonth(), today.getDate() - 1);
      const habits = rows.map(([title, description, streak, done], i) => ({
        id: String(i + 1),
        title,
        description,
        streak,
        completedToday: done,
        lastCompleted: key(done ? today : yesterday),
      }));
      const save = (name, value) => localStorage.setItem(`flutter.${name}`, JSON.stringify(value));
      save('habits', JSON.stringify(habits));
      save('appLanguage', lang);
      save('focusDoneDay', key(today));
      save('focusDoneCount', 2);
    }, [lang, HABITS[lang]]);

    const page = await context.newPage();
    await page.goto(base, { waitUntil: 'networkidle' });
    await page.waitForTimeout(6000); // first frame and fonts

    const tabWidth = WIDTH / TABS.length;
    for (let i = 0; i < TABS.length; i++) {
      await page.mouse.click(tabWidth * (i + 0.5), HEIGHT - 35);
      await page.waitForTimeout(2000);
      if (TABS[i] === 'coach') {
        // The message box sits just above the bottom bar, the send button
        // at its right.
        await page.mouse.click(150, HEIGHT - 95);
        await page.waitForTimeout(800);
        await page.keyboard.type(QUESTION[lang], { delay: 20 });
        await page.waitForTimeout(500);
        await page.mouse.click(WIDTH - 33, HEIGHT - 95);
        await page.waitForTimeout(3000);
      }
      // Park the pointer where it highlights nothing.
      await page.mouse.move(WIDTH / 2, 330);
      await page.waitForTimeout(700);
      const file = `${out}/${lang}-${i + 1}-${TABS[i]}.png`;
      await page.screenshot({ path: file });
      console.log(file);
    }
    await context.close();
  }
  await browser.close();
})().catch((error) => {
  console.error(error);
  process.exit(1);
});
