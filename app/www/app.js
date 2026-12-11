/* ==============================================================
   File:    app/www/app.js
   Project: Wells Under the City (edmonton-wells)
   Purpose: Browser-side helpers. Reports which well's popup is
            open (by licence), closes popups whose well has been
            filtered off the map, and highlights the active story
            stop.
   ============================================================== */

function reportOpenPopup() {
  var popup = document.querySelector(".maplibregl-popup .popup");
  Shiny.setInputValue("map_open_popup", popup ? popup.dataset.licence : null);
}

$(document).on("shiny:connected", function () {
  new MutationObserver(reportOpenPopup).observe(document.body, {
    childList: true,
    subtree: true
  });
});

Shiny.addCustomMessageHandler("close-popups", function (message) {
  document
    .querySelectorAll(".maplibregl-popup-close-button")
    .forEach(function (button) { button.click(); });
});

Shiny.addCustomMessageHandler("story-active", function (activeId) {
  document.querySelectorAll(".story-step").forEach(function (button) {
    button.classList.toggle("active", button.id === activeId);
  });
});