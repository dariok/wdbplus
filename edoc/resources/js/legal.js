/* jshint browser: true */
"use strict";

function cookieConsent() {
  Cookies.set("wdbplus_consent", "dismissed");
  $('#cookieConsent').hide();
}

$(function(){
  let consent = Cookies.get("wdbplus_consent")
    , content = ""
    , btnText = "";

  if ( consent !== "dismissed" ) {
    switch ( navigator.language ) {
      case "de":
      case "de-DE":
      case "de-AT":
      case "de-CH":
        content = "Diese Webseite benutzt Cookies, um Ihre Einstellungen und ggf. Anmeldeinformationen zu speichern. \
          Wir geben diese Daten nicht wissentlich an Dritte weiter.";
        btnText = "Verstanden!";
      default:
        content = "This website uses cookies to enable you to sign up to our services and improve your experience. We \
          do not knowingly share any information with third parties.";
        btnText = "Got it!";
    }
    $('main').prepend('<div id="cookieConsent"\
        style="background-color: black; color: white; padding: 15px;\
        display: flex;"><span>'+ content + '</span>\
      <br /><button id="cookieConsentOK"\
        style="background-color: yellow; padding: 10px; border-radius: 7.5px; \
        flex: 1 0 auto;">' + btnText + '</button></div>');
  }

  $(document).on('click', '#cookieConsentOK', () => { cookieConsent() });
});
