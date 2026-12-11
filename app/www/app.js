/* ==============================================================
   File:    app/www/app.js
   Project: Wells Under the City (edmonton-wells)
   Purpose: Browser-side helpers. Reports which popup is open
            (a well by licence, or a permit as "permit:<id>"),
            closes popups whose feature has left the map, and
            highlights the active story stop.
   ============================================================== */

function reportOpenPopup() {
  var popup = document.querySelector(".maplibregl-popup .popup");
  var id = null;
  if (popup) {
    if (popup.dataset.licence) {
      id = popup.dataset.licence;
    } else if (popup.dataset.permit) {
      id = "permit:" + popup.dataset.permit;
    }
  }
  Shiny.setInputValue("map_open_popup", id);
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