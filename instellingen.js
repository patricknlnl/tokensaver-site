/* =====================================================================
   INSTELLINGEN voor tokensaver.ai: pas hier de cijfers aan.
   Geldt voor de Engelse (index.html) en de Nederlandse pagina (nl/index.html).
   Getallen zonder aanhalingstekens, decimalen met een punt (5.2).
   ===================================================================== */
window.INSTELLINGEN = {
  besparingPct: 61,      // standaard besparing in de rekenhulp en in de teksten (%); SWE mini, Opus 5.5 op denkniveau max, plugin 0.60.5 met max-instructie
  afdrachtPct: 5,        // deel van de gemeten besparing dat van het tegoed af gaat (%)
  beeldFactor: 5.2,      // "bestand als afbeelding": zoveel keer minder tokens op Fable
  meting: { bedrag: 82, dagen: 5 },   // eigen meting: ~$ bespaard in ~dagen
  staffel: [             // vanaf dit bedrag ($) krijg je zoveel % tegoed extra
    { vanaf: 50,   bonus: 10 },
    { vanaf: 200,  bonus: 20 },
    { vanaf: 1000, bonus: 30 },
    { vanaf: 5000, bonus: 40 }
  ],
  startBedrag: 20, // startwaarde bij "Je betaalt" en de koopknop
  voorbeeldBetaling: 250, // voorbeeld in de FAQ en startwaarde bij "Je betaalt"
  standaardApi: 1000,     // startwaarde API-bijkoop per maand in de rekenhulp
  installCommando: "claude plugin install tokensaver-ai --marketplace https://tokensaver.ai/marketplace.json"
};
