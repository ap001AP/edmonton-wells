/* ==============================================================
   File:    app/www/app.js
   Project: Wells Under the City (edmonton-wells)
   Purpose: Browser-side helpers. Reports which well's popup is
            open (by licence) to the server, and closes popups on
            request when their well has been filtered off the map.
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