const toggle = document.getElementById("toggleMedia");

chrome.storage.sync.get({ hideMedia: true }, (data) => {
  toggle.checked = data.hideMedia;
});

toggle.addEventListener("change", () => {
  chrome.storage.sync.set({ hideMedia: toggle.checked });
});
