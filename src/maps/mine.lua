-- La miniera oltre la grotta: una mappa disegnata a caratteri (vedi src/blueprint.lua).
-- Qui si nasconde il Corvo e qui e' tenuto prigioniero Ettore, il padre di Anna.
return {
  name = "mine",
  fondo = "10126",
  -- la porta della grotta resta chiusa finche' Anna non da' la chiave
  chiusa = {
    dopo = "padre",
    titolo = "Grata di ferro",
    testo = {
      "Una grata di ferro sbarra la galleria. Oltre si sentono colpi di piccone.",
      "Serve una chiave."
    }
  },
  legenda = {
    ["#"] = "roccia",
    ["o"] = "roccia_oro",
    ["."] = "10126",
    [","] = "10124",
    [";"] = "terra",
    ["~"] = "lava",
    ["t"] = {"roccia", "40001"},
    ["B"] = "sbarre",
    ["D"] = {porta = "30005", dest = "cave", dest_x = 33, dest_y = 1},
    ["e"] = {"10126", punto = "inizio"},

    ["c"] = "cassa",
    ["b"] = "botte",
    ["s"] = "sacchi",
    ["k"] = "carro",
    ["m"] = "masso",
    ["n"] = "incudine",
    ["g"] = "tronchi",

    -- il foglio che tradisce chi paga i banditi
    ["L"] = {tile = "50001", text = "Un foglio inchiodato alla trave: 'Nessuno passi dalla strada fino alla luna nuova. Il carico parte di notte. La paga arriva col solito sigillo. - B.'"},

    -- il prigioniero: se ne va quando Bruno e' sconfitto
    ["E"] = {tile = "60022", nickname = "ettore", allow_x = 0, allow_y = 0, unless = "bruno_sconfitto"},

    ["x"] = {nemico = {code = "60046", nickname = "Sgherro", life = 80, damage = 14, exp = 30, money = 6, food = "A0033"}},
    ["y"] = {nemico = {code = "60041", nickname = "Sgherro", life = 90, damage = 16, exp = 35, money = 8, food = "A0029"}},
    ["C"] = {sotto = "terra", nemico = {
      code = "60048", nickname = "Il Corvo", boss = true, rage = true,
      life = 240, damage = 18, exp = 120, money = 40, sight = 7, leash = 10, food = "A0026",
      once = "corvo_sconfitto",
      intro = {
        "Cosi' sei tu quello che ha svuotato la mia grotta.",
        "Mi chiamano il Corvo. Sotto questa roccia c'e' abbastanza oro da comprare tutta Arcadia.",
        "E tu non uscirai di qui per raccontarlo."
      },
      outro = {
        "Fermo... fermo! Hai vinto.",
        "Io sono solo un manovale, capisci? Scavo, faccio paura alla gente, incasso.",
        "Chi mi paga porta l'elmo delle guardie. Chiedi al vecchio nella cella, lui sa tutto.",
        "Lasciami andare e non mi rivedrai mai piu'. Che cosa fai?"
      },
      choice = {
        {
          label = "Lascialo andare",
          flag = "corvo_risparmiato",
          items = {"C0001"},
          chat = {
            "Non lo dimentichero'. Tieni la mia balestra: dove vado non mi servira'.",
            "Un consiglio: il capitano Bruno sorride sempre. Non fidarti di chi sorride sempre."
          }
        },
        {
          label = "Prendi il suo oro e caccialo",
          flag = "corvo_punito",
          money = 80,
          chat = {
            "Ladro! Sei peggio di me!",
            "Tieniti pure il sacco. Tanto il capitano Bruno ne ha cento come quello."
          }
        }
      }
    }},
  },
  disegno = {
    "########################################",
    "########################################",
    "########################################",
    "########################t#ooo#too#ot####",
    "########################...,.....,..####",
    "#######################.,;;;;;;;;;;..###",
    "#####t##oo##o#t########,m.,.,.,,.c.;;o##",
    "####,,...,L..,,..##t###,,..,..C...s;;o##",
    "###.cc.........b........,..,....kk.;;###",
    "###.......,x,,.b,,.......,.........;;o##",
    "###.s,....,..n...######,,....,.,...;;###",
    "###,...,.....,..######t...y..,.....~,###",
    "#####,.################.g...,...,~~~.###",
    "#####,.################,,.,kk,.,~~~~.###",
    "#####..#################.,.,......,.####",
    "#####..#####################..##########",
    "#####..#####################..##########",
    "#####..#####################,.##########",
    "####t..t####################.,##########",
    "###..,..,################BBt..tBB#######",
    "##.c,,,...################,.....########",
    "##,b......###############,.....b.#######",
    "##,,,,,...###############.s..E..,#######",
    "##..,e.,s,###############,..,.,.,#######",
    "####tD##t###############################",
    "########################################",
  },
}
