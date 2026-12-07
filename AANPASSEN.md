# De website aanpassen

De site **tokensaver.ai** draait op GitHub Pages, vanuit de repo `patricknlnl/tokensaver-site`. De site bestaat uit drie bestanden, zonder build-stap: `index.html` (Engels, de hoofdpagina), `nl/index.html` (Nederlands) en `instellingen.js` (de cijfers, voor beide talen). Het domein staat bij GoDaddy en wijst via DNS naar GitHub.

## Iets aanpassen (in de browser)

1. Ga naar https://github.com/patricknlnl/tokensaver-site en klik op het bestand: `index.html` voor Engelse tekst, `nl/index.html` voor Nederlandse tekst, `instellingen.js` voor de cijfers.
2. Klik rechtsboven op het **potloodje** (Edit this file).
3. Druk op Ctrl+F en zoek wat je wilt veranderen:

| Wat je wilt aanpassen | Zoek naar |
|---|---|
| Besparing %, afdracht %, staffel, meetcijfers, 5,2×, installatiecommando | het bestand `instellingen.js` |
| Teksten van een sectie (pas een tekst in beide talen aan) | `<!-- HERO`, `<!-- HOE HET WERKT`, `<!-- FUNCTIES`, `<!-- REKENHULP`, `<!-- PRIJZEN`, `<!-- FAQ`, `<!-- INSTALLATIE` |
| Kleuren | `:root` (bovenaan; `--acc` is het groen) |

4. Klik op **Commit changes...** en daarna nog eens op **Commit changes**.
5. Na ongeveer een minuut staat de wijziging live. Ververs de site met Ctrl+F5.

Ging er iets mis? Open in de repo **History** (het klokje boven het bestand). Daar zie je elke eerdere versie terug en kun je de oude tekst terugzetten.

## Cijfers aanpassen in instellingen.js

```js
window.INSTELLINGEN = {
  besparingPct: 13,
  afdrachtPct: 5,
  beeldFactor: 5.2,
  meting: { bedrag: 82, dagen: 5 },
  staffel: [
    { vanaf: 50,   bonus: 10 },
    { vanaf: 200,  bonus: 20 },
    { vanaf: 1000, bonus: 30 },
    { vanaf: 5000, bonus: 40 }
  ],
  ...
};
```

Hier verander je alleen de getallen. Ze gelden voor de Engelse én de Nederlandse pagina. Rekenhulp, staffelblokken, FAQ en de teksten met deze cijfers passen zich vanzelf aan.

Let op drie regels:
- Gebruik een punt voor decimalen: `5.2`, niet `5,2`.
- Zet geen aanhalingstekens om getallen.
- Laat de komma's aan het eind van de regels staan.

Als de rekenhulp na een wijziging niets meer doet, zit er meestal een typfout in dit blok. Zet dan via History de vorige versie terug.

## Niet weghalen

- Het bestand `CNAME` in de repo (met `tokensaver.ai`). Zonder dat bestand werkt het eigen domein niet meer.
- De DNS-records bij GoDaddy: vier A-records `@` naar 185.199.108.153, 185.199.109.153, 185.199.110.153 en 185.199.111.153, en de CNAME `www` naar `patricknlnl.github.io`.
- Het bestand `en/index.html`: dat stuurt het oude adres tokensaver.ai/en/ door naar de hoofdpagina.

## Supportpagina's

De supportpagina staat in `support/index.html` (Engels, tokensaver.ai/support/) en `nl/support/index.html` (Nederlands, tokensaver.ai/nl/support/). Bezoekers stellen daar een vraag via een formulier; de server `api.tokensaver.ai` neemt hem aan. De bezoeker ziet alleen "ontvangen" en krijgt het antwoord per e-mail, nadat jij het op de beheerpagina hebt goedgekeurd.

Wat je mag aanpassen (doe het in beide talen):
- De koptekst, de inleiding en de privacyregel onder het formulier: zoek op `<!-- SUPPORT`.
- De meldingen die na het versturen verschijnen (wachten, antwoord, foutmeldingen): zoek op `var T=` onderaan. Verander alleen de tekst tussen de aanhalingstekens.

Niet veranderen: de namen van de velden (`email`, `onderwerp`, `bericht`, `versie`, `website`) en het adres `/support`. Daar rekent de server op. Het veld `website` is een onzichtbare valstrik voor spamrobots; laat het staan.

De links naar de supportpagina staan in de voettekst en onder de FAQ van `index.html` en `nl/index.html`.
