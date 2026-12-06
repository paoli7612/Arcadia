return {
  name = "anna",
  display = "Anna",
  quests = {
    {
      name = "eroe",
      title = "Una buona notizia",
      requires = "grotta",
      level_required = 1,
      completed = false,
      started = false,
      state = 1,
      chat = {
        start = {
          "La grotta e' libera? Davvero?",
          "Allora e' tutto vero quello che si dice di te!"
        },
        state = {
          "La grotta e' libera? Davvero?"
        },
        quit = {
          "Da quando sono arrivati i banditi il villaggio era tagliato fuori da tutto.",
          "Ora i mercanti torneranno, e forse anche chi se n'era andato. Grazie, a nome di tutti.",
          "Questa spada era di mio padre, capitano delle guardie. Ora e' tua.",
          "Pero'... c'e' una cosa che non mi fa dormire. Quando te la senti, torna a parlarmi."
        }
      },
      purpose = {
        talk = {},
        mission = {
          {quest = "grotta", label = "Libera la grotta", completed = false}
        }
      },
      reward = {
        money = 20,
        exp = 40,
        items = {"B0001"}
      }
    },
    {
      name = "padre",
      title = "L'uomo che non torno'",
      requires = "eroe",
      completed = false,
      chat = {
        start = {
          "Mio padre Ettore era il capitano delle guardie. Un anno fa parti' per la grotta, da solo.",
          "Diceva di aver visto qualcosa che non gli tornava. Non e' piu' rientrato.",
          "Bruno ha preso il suo posto e ha detto a tutti che era morto in una frana. Ma nessuno ha mai visto il corpo.",
          "E pensaci: i banditi sono arrivati DOPO. Come se qualcuno li avesse chiamati.",
          "Dicono che uno di loro sia rimasto nella grotta, ferito, nella sala oltre la lava. Fallo parlare."
        },
        state = {
          "Il bandito ferito e' nella grotta, nella sala oltre la lava.",
          "Chiedigli di mio padre. Ti prego."
        },
        quit = {
          "Vivo?! Mio padre e' vivo... e chi paga il Corvo porta il sigillo delle guardie?",
          "No. Non puo' essere uno dei nostri.",
          "Mio padre teneva una copia di tutte le chiavi. Questa apre la grata della miniera, in fondo alla grotta.",
          "Prendi anche questo, per il viaggio. E torna a parlarmi quando sei pronto."
        }
      },
      purpose = {
        talk = {
          {
            npc = "bandito",
            label = "il bandito ferito nella grotta",
            map = "cave",
            completed = false,
            chat = {
              "Non colpirmi! Ho chiuso con questa storia.",
              "Banditi, noi? Siamo minatori a giornata. Il Corvo ci paga per scavare e per far paura a chi passa.",
              "E il Corvo lo paga qualcuno di Arcadia. Ogni mese arriva una borsa chiusa col sigillo delle guardie.",
              "Il vecchio capitano? L'ho visto, si'. E' vivo, in una cella in fondo alla miniera.",
              "Ma la' sotto c'e' il Corvo. E il Corvo non e' come noi."
            }
          }
        },
        mission = {}
      },
      reward = {
        money = 30,
        exp = 40,
        items = {"A0026", "A0029"}
      }
    },
    {
      name = "miniera",
      title = "Nel buio della miniera",
      requires = "padre",
      completed = false,
      chat = {
        start = {
          "La miniera e' oltre la porta in fondo alla seconda sala della grotta.",
          "Trova mio padre. E se incontri questo Corvo... stai attento.",
          "Passa dal fabbro e dal mercante, prima: adesso che la strada e' libera hanno ripreso a vendere."
        },
        state = {
          "La miniera e' oltre la porta in fondo alla grotta. La chiave ce l'hai.",
          "Riportami notizie di mio padre."
        },
        quit = {
          "L'hai visto! Ha parlato! Papa'...",
          "E' stato Bruno. Bruno, che mi ha portato i fiori al funerale di un uomo vivo.",
          "Ha svuotato il villaggio per rubare in pace. Ha tenuto mio padre al buio per un anno.",
          "Lo trovi dove l'hai sempre trovato: sulla strada, a sorridere. Vai da lui.",
          "Qualunque cosa ti offra... ricordati di noi."
        }
      },
      purpose = {
        talk = {
          {
            npc = "ettore",
            label = "il prigioniero nella miniera",
            map = "mine",
            completed = false,
            chat = {
              "Una voce che non conosco... dopo un anno. Sei vero?",
              "Sono Ettore. Ero il capitano delle guardie di Arcadia.",
              "Un anno fa ho scoperto che Bruno, il mio secondo, vendeva di nascosto l'oro di questa miniera.",
              "Mi ha chiuso qui e ha raccontato a tutti che ero morto. I banditi li ha chiamati lui.",
              "Finche' la strada fa paura, nessuno viene a vedere. Il villaggio si e' svuotato perche' lui lo voleva vuoto.",
              "Le chiavi di questa cella le tiene Bruno. Vai da Anna, dille che sono vivo. Io qui... so aspettare."
            }
          }
        },
        mission = {
          {quest = "corvo_sconfitto", text = "Sconfiggi il Corvo nella miniera", completed = false}
        }
      },
      reward = {
        money = 40,
        exp = 80,
        items = {"A0026"}
      }
    },
    -- the two endings: which one is offered depends on the choice with Bruno
    {
      name = "giustizia",
      title = "Ritorno a casa",
      requires = "bruno_sconfitto",
      completed = false,
      instant = true,
      chat = {
        start = {
          "L'hanno visto tutti: Bruno in catene, portato via dalle sue stesse guardie.",
          "E papa' e' qui. E' magro, e' stanco, ma e' qui."
        },
        quit = {
          "Emily potra' tornare a trovarmi. I mercanti stanno gia' riaprendo le botteghe.",
          "Non ho piu' una spada da regalarti: quella di mio padre ce l'hai gia'. Ma questo oro e' della miniera, ed e' di tutti. Una parte e' tua.",
          "Grazie. A nome di Arcadia, grazie."
        }
      },
      purpose = {talk = {}, mission = {}},
      reward = {money = 150, exp = 150},
      finale = {
        title = "Arcadia e' libera",
        lines = {
          "Bruno e' stato giudicato dalle guardie che aveva ingannato.",
          "Ettore ha ripreso il suo posto, e la miniera e' tornata di tutti.",
          "Il villaggio, una casa alla volta, si sta riempiendo di nuovo.",
          "",
          "L'ombra del Corvo  -  fine"
        }
      }
    },
    {
      name = "silenzio",
      title = "Il prezzo del silenzio",
      requires = "fine_oro",
      completed = false,
      instant = true,
      chat = {
        start = {
          "Sei tornato. Allora? Hai parlato con Bruno?",
          "...Morto nel crollo. E tu c'eri.",
          "Ma l'altro giorno mi avevi detto che era vivo. Che ti aveva parlato."
        },
        quit = {
          "Perche' non mi guardi negli occhi?",
          "Hai le tasche piu' pesanti di ieri. Si sente da come cammini.",
          "Vattene. Il villaggio restera' vuoto, e adesso so anche perche'."
        }
      },
      purpose = {talk = {}, mission = {}},
      reward = {exp = 10},
      finale = {
        title = "Il prezzo del silenzio",
        lines = {
          "Bruno continua a sorridere sulla strada. I carri escono di notte.",
          "Ettore conta ancora i giorni dai turni dei picconi.",
          "Tu hai trecento monete, e una cosa che non puoi raccontare a nessuno.",
          "",
          "L'ombra del Corvo  -  fine"
        }
      }
    }
  },
  speak = {
    {"Io sono Anna. Questo villaggio era pieno di gente, una volta."},
    {"Hai visto il mio gatto? Si mette sempre nei guai."},
    {"Mia sorella Emily abita vicino a Steve. Non la vedo da quando la strada e' diventata pericolosa."},
  }
}
