return {
  name = "steve",
  display = "Steve",
  quests = {
      {
        name = "tutorial",
        title = "Benvenuto ad Arcadia",
        level_required = 1,
        completed = false,
        started = false,
        state = 1,
        chat = {
          start = {
            "Finalmente sveglio! Io sono Steve, benvenuto ad Arcadia.",
            "Qui fuori non e' piu' sicuro come una volta, quindi prima di partire impara le basi.",
            "Vai a parlare con Andy e con Emily, sono qui nei dintorni. Poi torna da me."
          },
          state = {
            "Sei ancora qui?",
            "Parla con Andy e con Emily, poi torna da me. Premi J se dimentichi cosa devi fare."
          },
          quit = {
            "Vedo che hai conosciuto tutti. Ottimo lavoro!",
            "Tieni, qualche moneta per il viaggio.",
            "Ora esci sulla strada: le guardie stanno cercando qualcuno che dia una mano."
          }
        },
        purpose = {
          talk = {
            {
              npc = "andy",
              label = "Andy",
              map = "spawn",
              completed = false,
              chat = {
                "Ti manda Steve? Allora ti insegno a difenderti.",
                "Con E attacchi con l'arma che hai in mano, con W passi dalla spada all'arco.",
                "Spada: premi E tre volte a ritmo. Il terzo colpo e' un fendente che fa il doppio del danno.",
                "Arco: tieni premuto E per tendere la corda e lascia per tirare. A corda tesa la freccia trapassa i nemici.",
                "Quando un nemico diventa giallo sta per colpire: premi Spazio in quel momento. Il tempo rallenta e il tuo prossimo colpo e' critico.",
                "Chi combatte bene accumula slancio, i rombi azzurri in basso. Con lo slancio, cambiare arma con W diventa un attacco. Provalo!"
              }
            },
            {
              npc = "emily",
              label = "Emily",
              map = "spawn",
              completed = false,
              chat = {
                "Ciao! Steve ti ha gia' messo al lavoro, vedo.",
                "Se ti feriscono, allontanati e riposa: dopo qualche secondo la vita torna da sola.",
                "Se hai fretta, premi F per mangiare. Il cibo lo trovi a volte addosso ai nemici.",
                "Con I apri lo zaino: da li' scegli cosa mangiare e quale arma impugnare. C'e' una cassa qui vicino, aprila con Q."
              }
            }
          },
          mission = {}
        },
        reward = {
          money = 10,
          exp = 10
        }
      }
    },
  speak = {
    {"Arcadia e' grande, ma comincia sempre dalla strada qui fuori."},
    {"Se ti perdi, premi J: il diario ti ricorda cosa stavi facendo."},
    {"Le guardie sulla strada sanno sempre dove c'e' bisogno di aiuto."},
  }
}
