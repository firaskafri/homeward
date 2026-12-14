# Till Tomorrow prelaunch page

Open `index.html` directly, or serve this directory as a static root. Paths also work under a subdirectory. There is no install step, JavaScript, remote font, tracking pixel, form, or backend. The only off-site links go to the founder’s original LinkedIn post. They invite discussion; clicking does not enroll the reader.

The example in the folded note is illustrative, not an app screenshot or user data. The page follows the system light/dark preference and uses local typefaces.

## Share card

`assets/social-card.png` is a 1200 × 630 image for a manual attachment, not a live link preview. Suggested alt text: “Till Tomorrow. Keep the thought. Close the workday. A workday shutdown app for Mac. A cream note with a rust-colored folded corner rests on a dark green background.” Edit `assets/social-card.svg` and export the PNG on macOS from this directory:

```sh
sips -s format png assets/social-card.svg --out assets/social-card.png
```

There is intentionally no canonical URL, absolute social-image URL, or download link. `noindex` is a staging hint to search engines, not access control. Confirm publication approval and the actual host before changing that setting or adding sharing metadata.