-- Guida Museale – opere del "museo demo"
-- Da eseguire nell'SQL Editor di Supabase dopo schema.sql. Rieseguirlo non crea doppioni.
-- Opere di pubblico dominio; immagini da Wikimedia Commons (indirizzi diretti di
-- upload.wikimedia.org, che funzionano anche nella versione web dell'app).

insert into public.opere (codice, titolo, autore, anno, immagine_url, testo) values
(
  '001',
  'Notte stellata',
  'Vincent van Gogh',
  '1889',
  'https://upload.wikimedia.org/wikipedia/commons/thumb/6/66/VanGogh-starry_night_ballance1.jpg/960px-VanGogh-starry_night_ballance1.jpg',
  $$Van Gogh dipinse la Notte stellata nel giugno del 1889, mentre era ricoverato nella casa di cura di Saint-Rémy-de-Provence, nel sud della Francia. Dalla finestra della sua stanza vedeva le colline e il cielo prima dell'alba, ma il quadro non è una veduta fedele: il villaggio con il campanile è in parte inventato, e il cielo è dipinto a memoria, di giorno, nello studio.

In primo piano un cipresso scuro sale come una fiamma e unisce la terra al cielo. Sopra le case si muovono grandi spirali di vento e di luce, con undici stelle circondate da aloni e una luna crescente arancione. La stella più luminosa, vicino al cipresso, è probabilmente Venere, che in quei giorni si vedeva all'alba.

Le pennellate sono spesse, corte e ben visibili, e danno al quadro un movimento continuo. Van Gogh non lo considerava tra le sue opere migliori. Oggi è al Museum of Modern Art di New York, dove arrivò nel 1941. Olio su tela, 73,7 × 92,1 cm.$$
),
(
  '002',
  'Gioconda',
  'Leonardo da Vinci',
  '1503–1519',
  'https://upload.wikimedia.org/wikipedia/commons/thumb/e/ec/Mona_Lisa%2C_by_Leonardo_da_Vinci%2C_from_C2RMF_retouched.jpg/960px-Mona_Lisa%2C_by_Leonardo_da_Vinci%2C_from_C2RMF_retouched.jpg',
  $$La Gioconda, chiamata anche Monna Lisa, ritrae con buona probabilità Lisa Gherardini, moglie del mercante fiorentino Francesco del Giocondo, da cui viene il nome del quadro. Leonardo la iniziò a Firenze intorno al 1503 e continuò a ritoccarla per anni: non la consegnò mai al committente e la portò con sé fino in Francia, dove morì nel 1519.

La donna è seduta su una loggia, con le mani incrociate, davanti a un paesaggio di rocce, acque e strade che si perdono in lontananza. Leonardo usa lo sfumato: passaggi di luce e ombra così morbidi che i contorni quasi spariscono, soprattutto agli angoli della bocca e degli occhi. Da qui nasce l'effetto del sorriso, che sembra cambiare a seconda di dove si guarda.

Nel 1911 il quadro fu rubato dal Louvre da Vincenzo Peruggia, un decoratore italiano, e ritrovato a Firenze nel 1913. Il furto lo rese famoso in tutto il mondo. Olio su tavola di pioppo, 77 × 53 cm, Museo del Louvre, Parigi.$$
),
(
  '003',
  'Nascita di Venere',
  'Sandro Botticelli',
  'ca. 1484–1485',
  'https://upload.wikimedia.org/wikipedia/commons/thumb/0/0b/Sandro_Botticelli_-_La_nascita_di_Venere_-_Google_Art_Project_-_edited.jpg/960px-Sandro_Botticelli_-_La_nascita_di_Venere_-_Google_Art_Project_-_edited.jpg',
  $$Botticelli dipinse la Nascita di Venere a Firenze, intorno al 1485, probabilmente per un membro della famiglia Medici o della loro cerchia. È uno dei primi grandi quadri del Rinascimento con un soggetto mitologico e non religioso.

Al centro Venere, la dea dell'amore e della bellezza, appena nata dalla spuma del mare, arriva a riva in piedi su una conchiglia. A sinistra Zefiro, il vento di ponente, abbracciato a una figura femminile, soffia per spingerla verso terra, tra una pioggia di rose. A destra una delle Ore, le divinità delle stagioni, le corre incontro con un mantello ricamato di fiori per coprirla.

La posa di Venere riprende le statue antiche della Venere pudica. Le figure sono allungate e leggere, con contorni netti, e i capelli e i panneggi sembrano mossi dal vento. Secondo molti studiosi il quadro riflette le idee dei filosofi neoplatonici fiorentini, per cui la bellezza era un modo per avvicinarsi al divino. Tempera su tela, 172,5 × 278,5 cm, Galleria degli Uffizi, Firenze.$$
),
(
  '004',
  'Ragazza con l''orecchino di perla',
  'Johannes Vermeer',
  'ca. 1665',
  'https://upload.wikimedia.org/wikipedia/commons/thumb/0/0f/1665_Girl_with_a_Pearl_Earring.jpg/960px-1665_Girl_with_a_Pearl_Earring.jpg',
  $$Vermeer dipinse la Ragazza con l'orecchino di perla a Delft, in Olanda, intorno al 1665. Non è un ritratto commissionato: è una "tronie", come si chiamavano allora gli studi di un volto con un'espressione o un costume particolare. Non sappiamo chi abbia posato.

La ragazza si volta verso di noi con le labbra socchiuse, come se stesse per dire qualcosa. Porta un turbante blu e giallo, un abito esotico per l'Olanda del tempo. Il blu è oltremare, un pigmento ricavato dai lapislazzuli e più costoso dell'oro. La perla all'orecchio è resa con due soli tocchi di luce; alcuni studiosi pensano che fosse in realtà vetro o stagno lucidato, perché una perla così grande sarebbe stata rarissima.

Lo sfondo oggi appare quasi nero, ma in origine era una tenda verde scuro: il colore si è alterato con il tempo. Il quadro fu venduto all'asta nel 1881 per pochissimo e donato poi al museo. Olio su tela, 44,5 × 39 cm, Mauritshuis, L'Aia.$$
),
(
  '005',
  'La grande onda di Kanagawa',
  'Katsushika Hokusai',
  'ca. 1830–1831',
  'https://upload.wikimedia.org/wikipedia/commons/thumb/a/a5/Tsunami_by_hokusai_19th_century.jpg/960px-Tsunami_by_hokusai_19th_century.jpg',
  $$La grande onda di Kanagawa è una stampa giapponese su legno, realizzata da Hokusai intorno al 1831, quando aveva più di settant'anni. Fa parte della serie Trentasei vedute del monte Fuji ed era venduta a un prezzo basso, per un pubblico vasto: ne furono stampate migliaia di copie, e per questo oggi si trova in molti musei del mondo.

Un'onda enorme, con la cresta che si apre in artigli di schiuma, sta per abbattersi su tre barche di pescatori piegati sui remi. In basso, piccolissimo, si vede il monte Fuji innevato. Il gioco delle proporzioni fa sembrare l'onda più alta della montagna, che rimane ferma e lontana mentre tutto il resto si muove.

Hokusai usò il blu di Prussia, un pigmento sintetico arrivato da poco in Giappone dall'Europa, che rendeva il mare più intenso e duraturo. Quando le stampe giapponesi arrivarono in Europa, la Grande onda influenzò pittori come Monet e Van Gogh e il musicista Debussy. Xilografia policroma, circa 25,7 × 37,9 cm.$$
),
(
  '006',
  'Impressione, levar del sole',
  'Claude Monet',
  '1872',
  'https://upload.wikimedia.org/wikipedia/commons/thumb/5/54/Claude_Monet%2C_Impression%2C_soleil_levant.jpg/960px-Claude_Monet%2C_Impression%2C_soleil_levant.jpg',
  $$Monet dipinse questo quadro nel 1872 dalla finestra di un albergo che dava sul porto di Le Havre, la città in cui era cresciuto. È il porto all'alba, con la nebbia che copre gru, alberi delle navi e ciminiere, e il sole arancione che si riflette nell'acqua.

Il quadro è fatto di pennellate rapide e leggere, quasi senza disegno: le barche in primo piano sono macchie scure, il riflesso del sole è una serie di tratti orizzontali. A Monet non interessava descrivere il porto nei dettagli, ma fissare l'effetto della luce in un momento preciso.

Nel 1874 il quadro fu esposto a Parigi nella prima mostra di un gruppo di pittori indipendenti. Il critico Louis Leroy, prendendo in giro proprio questo titolo, li chiamò "impressionisti", e il nome rimase. Nel 1985 fu rubato dal museo che lo conserva e ritrovato nel 1990. Olio su tela, 48 × 63 cm, Musée Marmottan Monet, Parigi.$$
)
-- Se l'opera esiste già aggiorna solo l'immagine (i testi restano quelli salvati).
on conflict (codice) do update set immagine_url = excluded.immagine_url;
