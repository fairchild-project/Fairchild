# =============================================================================
# MATICA A MAPA MEDZINARODNEHO SPOLUAUTORSTVA
# =============================================================================
# Zachovany povodny vzhlad, TOP 30 a logika kodov krajin.
# Vystupy: slovensky 4K PNG, anglicky 4K PNG a jeden XLSX.
# =============================================================================

local({
  options(stringsAsFactors = FALSE, scipen = 999)

  # ______________________________
  # NASTAVENIA
  # ______________________________
  INPUT_FILE <- getOption("bibliometria.wos_file", "")
  START_YEAR <- NA_integer_
  END_YEAR <- NA_integer_
  TOP_N_MATRIX <- 30L
  TOP_LINKS_EU <- 30L
  FIG_W <- 3840L
  FIG_H <- 2160L
  DPI <- 300L
  FONT_FAM <- "Times New Roman"
  FONT_SIZE <- 11

  # Zachovany vzhlad poslednej verzie / vzoroveho obrazka.
  PALETTE <- c("#16296B", "#3F7FBF", "#67B9BF", "#A8D66D")
  COL_LINK <- "#8B1E3F"
  COL_TEXT <- "#111111"
  EUROPE_X <- c(-25, 50)
  EUROPE_Y <- c(30, 72)

  # Vlastne overene aliasy mozno doplnit ako c("NAZOV Z WOS" = "ISO2").
  # Historicke staty (napr. USSR) sa bez rozhodnutia autora NEPRERADUJU
  # k dnesnym statom. Nerozpoznane nazvy sa vypisu do kontrolneho Excelu.
  EXTRA_ALIASES <- c()

  # ______________________________
  # 2. SLOVNIK ISO2 / ISO3
  # ______________________________
  # Datovy slovnik je pribaleny: nevyzaduje dalsi balik ani stahovanie.
  # Zaklad: ISO 3166-1, pycountry 24.6.1 (249 krajin a uzemi), plus aliasy WoS.
  # Rozsirenie: Kosovo = XK; XKX a XXK su alternativne pouzivatelske kody.
  # Stlpce ISO2/ISO3 ostavaju pomenovane rovnako pre kompatibilitu.
  # Kosovo sa NEZLUCUJE so Srbskom (RS); Srbsko a historicke nazvy sa nemenia.
  # https://dd.eionet.europa.eu/vocabularyconcept/eurostat/geo/XK/view
  # https://www.consilium.europa.eu/prado/en/prado-documents/XKX/index.html
  # https://www.iso.org/iso-3166-country-codes.html
  # https://github.com/pycountry/pycountry

  KOSOVO_NOTE <- paste(
    "Kosovo sa eviduje samostatne pod pouzivatelskym kodom XK (aliasy XKX/XXK).",
    "Nejde o oficialne pridelene ISO kody; Kosovo sa nezlucuje so Srbskom (RS)."
  )

  ISO_DATA <- paste(c(
    "ISO2|ISO3|Stat|Aliasy",
    "AD|AND|Andorra|Andorra;Principality of Andorra",
    "AE|ARE|United Arab Emirates|United Arab Emirates",
    "AF|AFG|Afghanistan|Afghanistan;Islamic Republic of Afghanistan",
    "AG|ATG|Antigua and Barbuda|Antigua and Barbuda",
    "AI|AIA|Anguilla|Anguilla",
    "AL|ALB|Albania|Albania;Republic of Albania",
    "AM|ARM|Armenia|Armenia;Republic of Armenia",
    "AO|AGO|Angola|Angola;Republic of Angola",
    "AQ|ATA|Antarctica|Antarctica",
    "AR|ARG|Argentina|Argentina;Argentine Republic",
    "AS|ASM|American Samoa|American Samoa",
    "AT|AUT|Austria|Austria;Republic of Austria",
    "AU|AUS|Australia|Australia",
    "AW|ABW|Aruba|Aruba",
    "AX|ALA|\u00c5land Islands|\u00c5land Islands",
    "AZ|AZE|Azerbaijan|Azerbaijan;Republic of Azerbaijan",
    "BA|BIH|Bosnia and Herzegovina|Bosnia and Herzegovina;Republic of Bosnia and Herzegovina",
    "BB|BRB|Barbados|Barbados",
    "BD|BGD|Bangladesh|Bangladesh;People's Republic of Bangladesh",
    "BE|BEL|Belgium|Belgium;Kingdom of Belgium",
    "BF|BFA|Burkina Faso|Burkina Faso",
    "BG|BGR|Bulgaria|Bulgaria;Republic of Bulgaria",
    "BH|BHR|Bahrain|Bahrain;Kingdom of Bahrain",
    "BI|BDI|Burundi|Burundi;Republic of Burundi",
    "BJ|BEN|Benin|Benin;Republic of Benin",
    "BL|BLM|Saint Barth\u00e9lemy|Saint Barth\u00e9lemy",
    "BM|BMU|Bermuda|Bermuda",
    "BN|BRN|Brunei|Brunei Darussalam",
    "BO|BOL|Bolivia|Bolivia, Plurinational State of;Plurinational State of Bolivia;Bolivia",
    "BQ|BES|Bonaire, Sint Eustatius and Saba|Bonaire, Sint Eustatius and Saba",
    "BR|BRA|Brazil|Brazil;Federative Republic of Brazil",
    "BS|BHS|Bahamas|Bahamas;Commonwealth of the Bahamas",
    "BT|BTN|Bhutan|Bhutan;Kingdom of Bhutan",
    "BV|BVT|Bouvet Island|Bouvet Island",
    "BW|BWA|Botswana|Botswana;Republic of Botswana",
    "BY|BLR|Belarus|Belarus;Republic of Belarus",
    "BZ|BLZ|Belize|Belize",
    "CA|CAN|Canada|Canada",
    "CC|CCK|Cocos (Keeling) Islands|Cocos (Keeling) Islands",
    "CD|COD|Democratic Republic of the Congo|Congo, The Democratic Republic of the",
    "CF|CAF|Central African Republic|Central African Republic",
    "CG|COG|Republic of the Congo|Congo;Republic of the Congo",
    "CH|CHE|Switzerland|Switzerland;Swiss Confederation",
    "CI|CIV|C\u00f4te d'Ivoire|C\u00f4te d'Ivoire;Republic of C\u00f4te d'Ivoire",
    "CK|COK|Cook Islands|Cook Islands",
    "CL|CHL|Chile|Chile;Republic of Chile",
    "CM|CMR|Cameroon|Cameroon;Republic of Cameroon",
    "CN|CHN|China|China;People's Republic of China",
    "CO|COL|Colombia|Colombia;Republic of Colombia",
    "CR|CRI|Costa Rica|Costa Rica;Republic of Costa Rica",
    "CU|CUB|Cuba|Cuba;Republic of Cuba",
    "CV|CPV|Cabo Verde|Cabo Verde;Republic of Cabo Verde",
    "CW|CUW|Cura\u00e7ao|Cura\u00e7ao",
    "CX|CXR|Christmas Island|Christmas Island",
    "CY|CYP|Cyprus|Cyprus;Republic of Cyprus",
    "CZ|CZE|Czechia|Czechia;Czech Republic",
    "DE|DEU|Germany|Germany;Federal Republic of Germany",
    "DJ|DJI|Djibouti|Djibouti;Republic of Djibouti",
    "DK|DNK|Denmark|Denmark;Kingdom of Denmark",
    "DM|DMA|Dominica|Dominica;Commonwealth of Dominica",
    "DO|DOM|Dominican Republic|Dominican Republic",
    "DZ|DZA|Algeria|Algeria;People's Democratic Republic of Algeria",
    "EC|ECU|Ecuador|Ecuador;Republic of Ecuador",
    "EE|EST|Estonia|Estonia;Republic of Estonia",
    "EG|EGY|Egypt|Egypt;Arab Republic of Egypt",
    "EH|ESH|Western Sahara|Western Sahara",
    "ER|ERI|Eritrea|Eritrea;the State of Eritrea",
    "ES|ESP|Spain|Spain;Kingdom of Spain",
    "ET|ETH|Ethiopia|Ethiopia;Federal Democratic Republic of Ethiopia",
    "FI|FIN|Finland|Finland;Republic of Finland",
    "FJ|FJI|Fiji|Fiji;Republic of Fiji",
    "FK|FLK|Falkland Islands (Malvinas)|Falkland Islands (Malvinas)",
    "FM|FSM|Micronesia, Federated States of|Micronesia, Federated States of;Federated States of Micronesia",
    "FO|FRO|Faroe Islands|Faroe Islands",
    "FR|FRA|France|France;French Republic",
    "GA|GAB|Gabon|Gabon;Gabonese Republic",
    "GB|GBR|United Kingdom|United Kingdom;United Kingdom of Great Britain and Northern Ireland",
    "GD|GRD|Grenada|Grenada",
    "GE|GEO|Georgia|Georgia",
    "GF|GUF|French Guiana|French Guiana",
    "GG|GGY|Guernsey|Guernsey",
    "GH|GHA|Ghana|Ghana;Republic of Ghana",
    "GI|GIB|Gibraltar|Gibraltar",
    "GL|GRL|Greenland|Greenland",
    "GM|GMB|Gambia|Gambia;Republic of the Gambia",
    "GN|GIN|Guinea|Guinea;Republic of Guinea",
    "GP|GLP|Guadeloupe|Guadeloupe",
    "GQ|GNQ|Equatorial Guinea|Equatorial Guinea;Republic of Equatorial Guinea",
    "GR|GRC|Greece|Greece;Hellenic Republic",
    "GS|SGS|South Georgia and the South Sandwich Islands|South Georgia and the South Sandwich Islands",
    "GT|GTM|Guatemala|Guatemala;Republic of Guatemala",
    "GU|GUM|Guam|Guam",
    "GW|GNB|Guinea-Bissau|Guinea-Bissau;Republic of Guinea-Bissau",
    "GY|GUY|Guyana|Guyana;Republic of Guyana",
    "HK|HKG|Hong Kong|Hong Kong;Hong Kong Special Administrative Region of China",
    "HM|HMD|Heard Island and McDonald Islands|Heard Island and McDonald Islands",
    "HN|HND|Honduras|Honduras;Republic of Honduras",
    "HR|HRV|Croatia|Croatia;Republic of Croatia",
    "HT|HTI|Haiti|Haiti;Republic of Haiti",
    "HU|HUN|Hungary|Hungary",
    "ID|IDN|Indonesia|Indonesia;Republic of Indonesia",
    "IE|IRL|Ireland|Ireland",
    "IL|ISR|Israel|Israel;State of Israel",
    "IM|IMN|Isle of Man|Isle of Man",
    "IN|IND|India|India;Republic of India",
    "IO|IOT|British Indian Ocean Territory|British Indian Ocean Territory",
    "IQ|IRQ|Iraq|Iraq;Republic of Iraq",
    "IR|IRN|Iran|Iran, Islamic Republic of;Islamic Republic of Iran;Iran",
    "IS|ISL|Iceland|Iceland;Republic of Iceland",
    "IT|ITA|Italy|Italy;Italian Republic",
    "JE|JEY|Jersey|Jersey",
    "JM|JAM|Jamaica|Jamaica",
    "JO|JOR|Jordan|Jordan;Hashemite Kingdom of Jordan",
    "JP|JPN|Japan|Japan",
    "KE|KEN|Kenya|Kenya;Republic of Kenya",
    "KG|KGZ|Kyrgyzstan|Kyrgyzstan;Kyrgyz Republic",
    "KH|KHM|Cambodia|Cambodia;Kingdom of Cambodia",
    "KI|KIR|Kiribati|Kiribati;Republic of Kiribati",
    "KM|COM|Comoros|Comoros;Union of the Comoros",
    "KN|KNA|Saint Kitts and Nevis|Saint Kitts and Nevis",
    "KP|PRK|North Korea|Korea, Democratic People's Republic of;Democratic People's Republic of Korea;North Korea",
    "KR|KOR|South Korea|Korea, Republic of;South Korea",
    "KW|KWT|Kuwait|Kuwait;State of Kuwait",
    "KY|CYM|Cayman Islands|Cayman Islands",
    "KZ|KAZ|Kazakhstan|Kazakhstan;Republic of Kazakhstan",
    "LA|LAO|Laos|Lao People's Democratic Republic;Laos",
    "LB|LBN|Lebanon|Lebanon;Lebanese Republic",
    "LC|LCA|Saint Lucia|Saint Lucia",
    "LI|LIE|Liechtenstein|Liechtenstein;Principality of Liechtenstein",
    "LK|LKA|Sri Lanka|Sri Lanka;Democratic Socialist Republic of Sri Lanka",
    "LR|LBR|Liberia|Liberia;Republic of Liberia",
    "LS|LSO|Lesotho|Lesotho;Kingdom of Lesotho",
    "LT|LTU|Lithuania|Lithuania;Republic of Lithuania",
    "LU|LUX|Luxembourg|Luxembourg;Grand Duchy of Luxembourg",
    "LV|LVA|Latvia|Latvia;Republic of Latvia",
    "LY|LBY|Libya|Libya",
    "MA|MAR|Morocco|Morocco;Kingdom of Morocco",
    "MC|MCO|Monaco|Monaco;Principality of Monaco",
    "MD|MDA|Moldova|Moldova, Republic of;Republic of Moldova;Moldova",
    "ME|MNE|Montenegro|Montenegro",
    "MF|MAF|Saint Martin (French part)|Saint Martin (French part)",
    "MG|MDG|Madagascar|Madagascar;Republic of Madagascar",
    "MH|MHL|Marshall Islands|Marshall Islands;Republic of the Marshall Islands",
    "MK|MKD|North Macedonia|North Macedonia;Republic of North Macedonia",
    "ML|MLI|Mali|Mali;Republic of Mali",
    "MM|MMR|Myanmar|Myanmar;Republic of Myanmar",
    "MN|MNG|Mongolia|Mongolia",
    "MO|MAC|Macao|Macao;Macao Special Administrative Region of China",
    "MP|MNP|Northern Mariana Islands|Northern Mariana Islands;Commonwealth of the Northern Mariana Islands",
    "MQ|MTQ|Martinique|Martinique",
    "MR|MRT|Mauritania|Mauritania;Islamic Republic of Mauritania",
    "MS|MSR|Montserrat|Montserrat",
    "MT|MLT|Malta|Malta;Republic of Malta",
    "MU|MUS|Mauritius|Mauritius;Republic of Mauritius",
    "MV|MDV|Maldives|Maldives;Republic of Maldives",
    "MW|MWI|Malawi|Malawi;Republic of Malawi",
    "MX|MEX|Mexico|Mexico;United Mexican States",
    "MY|MYS|Malaysia|Malaysia",
    "MZ|MOZ|Mozambique|Mozambique;Republic of Mozambique",
    "NA|NAM|Namibia|Namibia;Republic of Namibia",
    "NC|NCL|New Caledonia|New Caledonia",
    "NE|NER|Niger|Niger;Republic of the Niger",
    "NF|NFK|Norfolk Island|Norfolk Island",
    "NG|NGA|Nigeria|Nigeria;Federal Republic of Nigeria",
    "NI|NIC|Nicaragua|Nicaragua;Republic of Nicaragua",
    "NL|NLD|Netherlands|Netherlands;Kingdom of the Netherlands",
    "NO|NOR|Norway|Norway;Kingdom of Norway",
    "NP|NPL|Nepal|Nepal;Federal Democratic Republic of Nepal",
    "NR|NRU|Nauru|Nauru;Republic of Nauru",
    "NU|NIU|Niue|Niue",
    "NZ|NZL|New Zealand|New Zealand",
    "OM|OMN|Oman|Oman;Sultanate of Oman",
    "PA|PAN|Panama|Panama;Republic of Panama",
    "PE|PER|Peru|Peru;Republic of Peru",
    "PF|PYF|French Polynesia|French Polynesia",
    "PG|PNG|Papua New Guinea|Papua New Guinea;Independent State of Papua New Guinea",
    "PH|PHL|Philippines|Philippines;Republic of the Philippines",
    "PK|PAK|Pakistan|Pakistan;Islamic Republic of Pakistan",
    "PL|POL|Poland|Poland;Republic of Poland",
    "PM|SPM|Saint Pierre and Miquelon|Saint Pierre and Miquelon",
    "PN|PCN|Pitcairn|Pitcairn",
    "PR|PRI|Puerto Rico|Puerto Rico",
    "PS|PSE|Palestine|Palestine, State of;the State of Palestine",
    "PT|PRT|Portugal|Portugal;Portuguese Republic",
    "PW|PLW|Palau|Palau;Republic of Palau",
    "PY|PRY|Paraguay|Paraguay;Republic of Paraguay",
    "QA|QAT|Qatar|Qatar;State of Qatar",
    "RE|REU|R\u00e9union|R\u00e9union",
    "RO|ROU|Romania|Romania",
    "RS|SRB|Serbia|Serbia;Republic of Serbia",
    "RU|RUS|Russia|Russian Federation",
    "RW|RWA|Rwanda|Rwanda;Rwandese Republic",
    "SA|SAU|Saudi Arabia|Saudi Arabia;Kingdom of Saudi Arabia",
    "SB|SLB|Solomon Islands|Solomon Islands",
    "SC|SYC|Seychelles|Seychelles;Republic of Seychelles",
    "SD|SDN|Sudan|Sudan;Republic of the Sudan",
    "SE|SWE|Sweden|Sweden;Kingdom of Sweden",
    "SG|SGP|Singapore|Singapore;Republic of Singapore",
    "SH|SHN|Saint Helena, Ascension and Tristan da Cunha|Saint Helena, Ascension and Tristan da Cunha",
    "SI|SVN|Slovenia|Slovenia;Republic of Slovenia",
    "SJ|SJM|Svalbard and Jan Mayen|Svalbard and Jan Mayen",
    "SK|SVK|Slovakia|Slovakia;Slovak Republic",
    "SL|SLE|Sierra Leone|Sierra Leone;Republic of Sierra Leone",
    "SM|SMR|San Marino|San Marino;Republic of San Marino",
    "SN|SEN|Senegal|Senegal;Republic of Senegal",
    "SO|SOM|Somalia|Somalia;Federal Republic of Somalia",
    "SR|SUR|Suriname|Suriname;Republic of Suriname",
    "SS|SSD|South Sudan|South Sudan;Republic of South Sudan",
    "ST|STP|Sao Tome and Principe|Sao Tome and Principe;Democratic Republic of Sao Tome and Principe",
    "SV|SLV|El Salvador|El Salvador;Republic of El Salvador",
    "SX|SXM|Sint Maarten (Dutch part)|Sint Maarten (Dutch part)",
    "SY|SYR|Syria|Syrian Arab Republic;Syria",
    "SZ|SWZ|Eswatini|Eswatini;Kingdom of Eswatini",
    "TC|TCA|Turks and Caicos Islands|Turks and Caicos Islands",
    "TD|TCD|Chad|Chad;Republic of Chad",
    "TF|ATF|French Southern Territories|French Southern Territories",
    "TG|TGO|Togo|Togo;Togolese Republic",
    "TH|THA|Thailand|Thailand;Kingdom of Thailand",
    "TJ|TJK|Tajikistan|Tajikistan;Republic of Tajikistan",
    "TK|TKL|Tokelau|Tokelau",
    "TL|TLS|Timor-Leste|Timor-Leste;Democratic Republic of Timor-Leste",
    "TM|TKM|Turkmenistan|Turkmenistan",
    "TN|TUN|Tunisia|Tunisia;Republic of Tunisia",
    "TO|TON|Tonga|Tonga;Kingdom of Tonga",
    "TR|TUR|Turkey|T\u00fcrkiye;Republic of T\u00fcrkiye",
    "TT|TTO|Trinidad and Tobago|Trinidad and Tobago;Republic of Trinidad and Tobago",
    "TV|TUV|Tuvalu|Tuvalu",
    "TW|TWN|Taiwan|Taiwan, Province of China;Taiwan",
    "TZ|TZA|Tanzania|Tanzania, United Republic of;United Republic of Tanzania;Tanzania",
    "UA|UKR|Ukraine|Ukraine",
    "UG|UGA|Uganda|Uganda;Republic of Uganda",
    "UM|UMI|United States Minor Outlying Islands|United States Minor Outlying Islands",
    "US|USA|United States|United States;United States of America",
    "UY|URY|Uruguay|Uruguay;Eastern Republic of Uruguay",
    "UZ|UZB|Uzbekistan|Uzbekistan;Republic of Uzbekistan",
    "VA|VAT|Holy See (Vatican City State)|Holy See (Vatican City State)",
    "VC|VCT|Saint Vincent and the Grenadines|Saint Vincent and the Grenadines",
    "VE|VEN|Venezuela|Venezuela, Bolivarian Republic of;Bolivarian Republic of Venezuela;Venezuela",
    "VG|VGB|Virgin Islands, British|Virgin Islands, British;British Virgin Islands",
    "VI|VIR|Virgin Islands, U.S.|Virgin Islands, U.S.;Virgin Islands of the United States",
    "VN|VNM|Vietnam|Viet Nam;Socialist Republic of Viet Nam;Vietnam",
    "VU|VUT|Vanuatu|Vanuatu;Republic of Vanuatu",
    "WF|WLF|Wallis and Futuna|Wallis and Futuna",
    "WS|WSM|Samoa|Samoa;Independent State of Samoa",
    "XK|XKX|Kosovo|Kosovo;Republic of Kosovo;Kosovo Republic;Kosova;Republic of Kosova;Kosove;Republika e Kosoves;Republika Kosovo;Kosovo (UNSCR 1244/1999);Kosovo (under UNSCR 1244/1999);XXK",
    "YE|YEM|Yemen|Yemen;Republic of Yemen",
    "YT|MYT|Mayotte|Mayotte",
    "ZA|ZAF|South Africa|South Africa;Republic of South Africa",
    "ZM|ZMB|Zambia|Zambia;Republic of Zambia",
    "ZW|ZWE|Zimbabwe|Zimbabwe;Republic of Zimbabwe"
  ), collapse = "\n")

  COUNTRY_DICT <- utils::read.table(
    text = ISO_DATA, sep = "|", header = TRUE, quote = "", comment.char = "",
    stringsAsFactors = FALSE, check.names = FALSE, na.strings = ""
  )
  # ______________________________
  # SLOVENSKE NAZVY KRAJIN
  # ______________________________
  SK_NAMES <- c(
    "AD" = "Andorra",
    "AE" = "Spojené arabské emiráty",
    "AF" = "Afganistan",
    "AG" = "Antigua a Barbuda",
    "AI" = "Anguilla",
    "AL" = "Albánsko",
    "AM" = "Arménsko",
    "AO" = "Angola",
    "AQ" = "Antarktída",
    "AR" = "Argentína",
    "AS" = "Americká Samoa",
    "AT" = "Rakúsko",
    "AU" = "Austrália",
    "AW" = "Aruba",
    "AX" = "Alandy",
    "AZ" = "Azerbajdžan",
    "BA" = "Bosna a Hercegovina",
    "BB" = "Barbados",
    "BD" = "Bangladéš",
    "BE" = "Belgicko",
    "BF" = "Burkina Faso",
    "BG" = "Bulharsko",
    "BH" = "Bahrajn",
    "BI" = "Burundi",
    "BJ" = "Benin",
    "BL" = "Svätý Bartolomej",
    "BM" = "Bermudy",
    "BN" = "Brunej",
    "BO" = "Bolívia",
    "BQ" = "Karibské Holandsko",
    "BR" = "Brazília",
    "BS" = "Bahamy",
    "BT" = "Bhután",
    "BV" = "Bouvetov ostrov",
    "BW" = "Botswana",
    "BY" = "Bielorusko",
    "BZ" = "Belize",
    "CA" = "Kanada",
    "CC" = "Kokosové ostrovy",
    "CD" = "Konžská demokratická republika",
    "CF" = "Stredoafrická republika",
    "CG" = "Konžská republika",
    "CH" = "Švajčiarsko",
    "CI" = "Pobrežie Slonoviny",
    "CK" = "Cookove ostrovy",
    "CL" = "Čile",
    "CM" = "Kamerun",
    "CN" = "Čína",
    "CO" = "Kolumbia",
    "CR" = "Kostarika",
    "CU" = "Kuba",
    "CV" = "Kapverdy",
    "CW" = "Curaçao",
    "CX" = "Vianočný ostrov",
    "CY" = "Cyprus",
    "CZ" = "Česko",
    "DE" = "Nemecko",
    "DJ" = "Džibutsko",
    "DK" = "Dánsko",
    "DM" = "Dominika",
    "DO" = "Dominikánska republika",
    "DZ" = "Alžírsko",
    "EC" = "Ekvádor",
    "EE" = "Estónsko",
    "EG" = "Egypt",
    "EH" = "Západná Sahara",
    "ER" = "Eritrea",
    "ES" = "Španielsko",
    "ET" = "Etiópia",
    "FI" = "Fínsko",
    "FJ" = "Fidži",
    "FK" = "Falklandy",
    "FM" = "Mikronézia",
    "FO" = "Faerské ostrovy",
    "FR" = "Francúzsko",
    "GA" = "Gabon",
    "GB" = "Spojené kráľovstvo",
    "GD" = "Grenada",
    "GE" = "Gruzínsko",
    "GF" = "Francúzska Guyana",
    "GG" = "Guernsey",
    "GH" = "Ghana",
    "GI" = "Gibraltár",
    "GL" = "Grónsko",
    "GM" = "Gambia",
    "GN" = "Guinea",
    "GP" = "Guadeloupe",
    "GQ" = "Rovníková Guinea",
    "GR" = "Grécko",
    "GS" = "Južná Georgia a Južné Sandwichove ostrovy",
    "GT" = "Guatemala",
    "GU" = "Guam",
    "GW" = "Guinea-Bissau",
    "GY" = "Guyana",
    "HK" = "Hongkong – OAO Číny",
    "HM" = "Heardov ostrov a Macdonaldove ostrovy",
    "HN" = "Honduras",
    "HR" = "Chorvátsko",
    "HT" = "Haiti",
    "HU" = "Maďarsko",
    "ID" = "Indonézia",
    "IE" = "Írsko",
    "IL" = "Izrael",
    "IM" = "Ostrov Man",
    "IN" = "India",
    "IO" = "Britské indickooceánske územie",
    "IQ" = "Irak",
    "IR" = "Irán",
    "IS" = "Island",
    "IT" = "Taliansko",
    "JE" = "Jersey",
    "JM" = "Jamajka",
    "JO" = "Jordánsko",
    "JP" = "Japonsko",
    "KE" = "Keňa",
    "KG" = "Kirgizsko",
    "KH" = "Kambodža",
    "KI" = "Kiribati",
    "KM" = "Komory",
    "KN" = "Svätý Krištof a Nevis",
    "KP" = "Severná Kórea",
    "KR" = "Južná Kórea",
    "KW" = "Kuvajt",
    "KY" = "Kajmanie ostrovy",
    "KZ" = "Kazachstan",
    "LA" = "Laos",
    "LB" = "Libanon",
    "LC" = "Svätá Lucia",
    "LI" = "Lichtenštajnsko",
    "LK" = "Srí Lanka",
    "LR" = "Libéria",
    "LS" = "Lesotho",
    "LT" = "Litva",
    "LU" = "Luxembursko",
    "LV" = "Lotyšsko",
    "LY" = "Líbya",
    "MA" = "Maroko",
    "MC" = "Monako",
    "MD" = "Moldavsko",
    "ME" = "Čierna Hora",
    "MF" = "Svätý Martin (fr.)",
    "MG" = "Madagaskar",
    "MH" = "Marshallove ostrovy",
    "MK" = "Severné Macedónsko",
    "ML" = "Mali",
    "MM" = "Mjanmarsko",
    "MN" = "Mongolsko",
    "MO" = "Macao – OAO Číny",
    "MP" = "Severné Mariány",
    "MQ" = "Martinik",
    "MR" = "Mauritánia",
    "MS" = "Montserrat",
    "MT" = "Malta",
    "MU" = "Maurícius",
    "MV" = "Maldivy",
    "MW" = "Malawi",
    "MX" = "Mexiko",
    "MY" = "Malajzia",
    "MZ" = "Mozambik",
    "NA" = "Namíbia",
    "NC" = "Nová Kaledónia",
    "NE" = "Niger",
    "NF" = "Norfolk",
    "NG" = "Nigéria",
    "NI" = "Nikaragua",
    "NL" = "Holandsko",
    "NO" = "Nórsko",
    "NP" = "Nepál",
    "NR" = "Nauru",
    "NU" = "Niue",
    "NZ" = "Nový Zéland",
    "OM" = "Omán",
    "PA" = "Panama",
    "PE" = "Peru",
    "PF" = "Francúzska Polynézia",
    "PG" = "Papua-Nová Guinea",
    "PH" = "Filipíny",
    "PK" = "Pakistan",
    "PL" = "Poľsko",
    "PM" = "Saint Pierre a Miquelon",
    "PN" = "Pitcairnove ostrovy",
    "PR" = "Portoriko",
    "PS" = "Palestínske územia",
    "PT" = "Portugalsko",
    "PW" = "Palau",
    "PY" = "Paraguaj",
    "QA" = "Katar",
    "RE" = "Réunion",
    "RO" = "Rumunsko",
    "RS" = "Srbsko",
    "RU" = "Rusko",
    "RW" = "Rwanda",
    "SA" = "Saudská Arábia",
    "SB" = "Šalamúnove ostrovy",
    "SC" = "Seychely",
    "SD" = "Sudán",
    "SE" = "Švédsko",
    "SG" = "Singapur",
    "SH" = "Svätá Helena",
    "SI" = "Slovinsko",
    "SJ" = "Svalbard a Jan Mayen",
    "SK" = "Slovensko",
    "SL" = "Sierra Leone",
    "SM" = "San Maríno",
    "SN" = "Senegal",
    "SO" = "Somálsko",
    "SR" = "Surinam",
    "SS" = "Južný Sudán",
    "ST" = "Svätý Tomáš a Princov ostrov",
    "SV" = "Salvádor",
    "SX" = "Svätý Martin (hol.)",
    "SY" = "Sýria",
    "SZ" = "Eswatini",
    "TC" = "Turks a Caicos",
    "TD" = "Čad",
    "TF" = "Francúzske južné a antarktické územia",
    "TG" = "Togo",
    "TH" = "Thajsko",
    "TJ" = "Tadžikistan",
    "TK" = "Tokelau",
    "TL" = "Východný Timor",
    "TM" = "Turkménsko",
    "TN" = "Tunisko",
    "TO" = "Tonga",
    "TR" = "Turecko",
    "TT" = "Trinidad a Tobago",
    "TV" = "Tuvalu",
    "TW" = "Taiwan",
    "TZ" = "Tanzánia",
    "UA" = "Ukrajina",
    "UG" = "Uganda",
    "UM" = "Menšie odľahlé ostrovy USA",
    "US" = "Spojené štáty",
    "UY" = "Uruguaj",
    "UZ" = "Uzbekistan",
    "VA" = "Vatikán",
    "VC" = "Svätý Vincent a Grenadíny",
    "VE" = "Venezuela",
    "VG" = "Britské Panenské ostrovy",
    "VI" = "Americké Panenské ostrovy",
    "VN" = "Vietnam",
    "VU" = "Vanuatu",
    "WF" = "Wallis a Futuna",
    "WS" = "Samoa",
    "XK" = "Kosovo",
    "YE" = "Jemen",
    "YT" = "Mayotte",
    "ZA" = "Južná Afrika",
    "ZM" = "Zambia",
    "ZW" = "Zimbabwe"
  )
  COUNTRY_DICT$Stat_SK <- unname(SK_NAMES[COUNTRY_DICT$ISO2])
  COUNTRY_DICT$Stat_SK[is.na(COUNTRY_DICT$Stat_SK)] <- COUNTRY_DICT$Stat[is.na(COUNTRY_DICT$Stat_SK)]

  stopifnot(!anyDuplicated(COUNTRY_DICT$ISO2),
            !anyDuplicated(COUNTRY_DICT$ISO3))

  country_key <- function(x) {
    x <- enc2utf8(as.character(x))
    x <- iconv(x, from = "UTF-8", to = "ASCII//TRANSLIT", sub = "")
    toupper(gsub("[^A-Za-z0-9]", "", x))
  }

  alias_rows <- lapply(seq_len(nrow(COUNTRY_DICT)), function(i) {
    vals <- c(COUNTRY_DICT$Stat[i], COUNTRY_DICT$ISO2[i], COUNTRY_DICT$ISO3[i],
              strsplit(COUNTRY_DICT$Aliasy[i], ";", fixed = TRUE)[[1L]])
    data.frame(Key = country_key(vals), ISO2 = COUNTRY_DICT$ISO2[i])
  })
  alias_table <- do.call(rbind, alias_rows)

  wos_aliases <- c(
    "USA" = "US", "U S A" = "US", "UNITED STATES OF AMERICA" = "US",
    "UK" = "GB", "U K" = "GB", "GREAT BRITAIN" = "GB",
    "ENGLAND" = "GB", "SCOTLAND" = "GB", "WALES" = "GB",
    "NORTH IRELAND" = "GB", "NORTHERN IRELAND" = "GB", "N IRELAND" = "GB",
    "PEOPLES R CHINA" = "CN", "PEOPLES REPUBLIC OF CHINA" = "CN",
    "P R CHINA" = "CN", "PR CHINA" = "CN", "CHINA MAINLAND" = "CN",
    "MAINLAND CHINA" = "CN", "CHINA PR" = "CN",
    "RUSSIA" = "RU", "RUSSIAN FEDERATION" = "RU",
    "CZECH REPUBLIC" = "CZ", "SLOVAK REPUBLIC" = "SK",
    "FED REP GER" = "DE", "FEDERAL REPUBLIC OF GERMANY" = "DE",
    "GERMANY FED REP" = "DE", "F R GERMANY" = "DE",
    # WoS v metadatach afiliacii casto pouziva kratke "KOREA" pre
    # Korejsku republiku (Juzna Korea, ISO2 KR). Zaznamy oznacene
    # NORTH KOREA / KOREA DEM ... zostavaju samostatne pod ISO2 KP.
    # Pri vyznamnej interpretacii odporucame manualne preverit C1.
    "SOUTH KOREA" = "KR", "REPUBLIC OF KOREA" = "KR", "KOREA REP" = "KR",
    "KOREA" = "KR",
    "NORTH KOREA" = "KP", "KOREA DEM PEOPLES REP" = "KP",
    "TAIWAN" = "TW", "TAIWAN ROC" = "TW", "TAIWAN R O C" = "TW",
    "IRAN" = "IR", "IRAN ISLAMIC REP" = "IR",
    "U ARAB EMIRATES" = "AE", "UAE" = "AE",
    "TURKEY" = "TR", "TURKIYE" = "TR", "TURKIYE REPUBLIC" = "TR",
    "VIETNAM" = "VN", "VIET NAM" = "VN",
    "MACEDONIA" = "MK", "MACEDONIA FYR" = "MK",
    "REPUBLIC OF MACEDONIA" = "MK", "NORTH MACEDONIA" = "MK",
    "BOSNIA HERZEGOVINA" = "BA", "BOSNIA & HERZEGOVINA" = "BA",
    "BOSNIA HERCEG" = "BA", "BOSNIA HERCEGOVINA" = "BA",
    "MOLDOVA" = "MD", "MOLDOVA REP" = "MD",
    "PALESTINE" = "PS", "PALESTINIAN TERRITORY" = "PS",
    "BRUNEI" = "BN", "BRUNEI DARUSSALAM" = "BN",
    "LAOS" = "LA", "LAO PDR" = "LA", "SYRIA" = "SY",
    "TANZANIA" = "TZ", "TANZANIA UNITED REP" = "TZ",
    "VENEZUELA" = "VE", "BOLIVIA" = "BO",
    "DEM REP CONGO" = "CD", "CONGO DEM REP" = "CD", "DR CONGO" = "CD",
    "REPUBLIC OF CONGO" = "CG", "CONGO REP" = "CG",
    "CAPE VERDE" = "CV", "SWAZILAND" = "SZ", "BURMA" = "MM",
    "IVORY COAST" = "CI", "COTE IVOIRE" = "CI",
    "VATICAN" = "VA", "VATICAN CITY" = "VA", "VATICAN CITY STATE" = "VA",
    "ST KITTS & NEVIS" = "KN", "ST LUCIA" = "LC",
    "ST VINCENT" = "VC", "TRINIDAD & TOBAGO" = "TT"
  )
  if (length(EXTRA_ALIASES)) {
    if (is.null(names(EXTRA_ALIASES)) ||
        any(!EXTRA_ALIASES %in% COUNTRY_DICT$ISO2)) {
      stop("EXTRA_ALIASES musi byt pomenovany vektor s overenymi kodmi ISO2.", call. = FALSE)
    }
    wos_aliases <- c(wos_aliases, EXTRA_ALIASES)
  }
  alias_table <- rbind(alias_table, data.frame(
    Key = country_key(names(wos_aliases)), ISO2 = unname(wos_aliases)
  ))
  alias_table <- unique(alias_table[nzchar(alias_table$Key), , drop = FALSE])
  ambiguous_keys <- names(which(vapply(
    split(alias_table$ISO2, alias_table$Key),
    function(z) length(unique(z)), integer(1)
  ) > 1L))
  if (length(ambiguous_keys)) {
    stop("Konflikt v slovniku krajin: ", paste(ambiguous_keys, collapse = ", "), call. = FALSE)
  }
  alias_table <- alias_table[!duplicated(alias_table$Key), , drop = FALSE]
  CODE_LOOKUP <- setNames(alias_table$ISO2, alias_table$Key)
  NAME_LOOKUP <- setNames(COUNTRY_DICT$Stat, COUNTRY_DICT$ISO2)
  NAME_SK_LOOKUP <- setNames(COUNTRY_DICT$Stat_SK, COUNTRY_DICT$ISO2)
  ISO3_LOOKUP <- setNames(COUNTRY_DICT$ISO3, COUNTRY_DICT$ISO2)

  country_to_iso2 <- function(x) unname(CODE_LOOKUP[country_key(x)])

  split_countries <- function(x) {
    if (!length(x) || is.na(x) || !nzchar(trimws(x))) return(character())
    vals <- trimws(unlist(strsplit(as.character(x), ";", fixed = TRUE)))
    vals <- vals[!is.na(vals) & nzchar(vals)]
    # Skutocne chybajuce hodnoty nie su stat. "NA" ostava platnym kodom Namibie.
    missing_keys <- c("UNKNOWN", "NOTREPORTED", "NOTAVAILABLE", "NULL", "UNDEFINED")
    vals <- vals[!country_key(vals) %in% missing_keys & toupper(vals) != "N/A"]
    unique(vals)
  }

  # Vysledkom je symetricka matica: diagonala = publikacie statu,
  # ostatne bunky = pocet spolocnych publikacii. Kazdy stat max. raz na dokument.
  build_count_matrix <- function(country_list) {
    codes <- sort(unique(unlist(country_list, use.names = FALSE)))
    codes <- codes[!is.na(codes) & nzchar(codes)]
    out <- matrix(0L, length(codes), length(codes), dimnames = list(codes, codes))
    for (cc in country_list) {
      cc <- unique(cc[!is.na(cc) & nzchar(cc)])
      if (length(cc)) out[cc, cc] <- out[cc, cc, drop = FALSE] + 1L
    }
    out
  }

  edges_from_matrix <- function(x) {
    ix <- which(upper.tri(x) & x > 0, arr.ind = TRUE)
    out <- data.frame(
      Skratka_1 = rownames(x)[ix[, 1L]],
      Skratka_2 = colnames(x)[ix[, 2L]],
      Spolocne_publikacie = as.integer(x[ix]), stringsAsFactors = FALSE
    )
    out <- out[order(-out$Spolocne_publikacie, out$Skratka_1, out$Skratka_2), , drop = FALSE]
    rownames(out) <- NULL
    out
  }

  # Male automaticke testy bez vstupnych dat. Kontroluju aj povodnu chybu SW/AU.
  expected <- c("DE", "DE", "DE", "SE", "CH", "AT", "AU", "SI", "SK", "CN", "GB", "GB")
  stopifnot(identical(country_to_iso2(c(
    "GERMANY", "Germany", "de", "SWEDEN", "SWITZERLAND", "AUSTRIA",
    "AUSTRALIA", "SLOVENIA", "SLOVAKIA", "PEOPLES R CHINA", "ENGLAND", "SCOTLAND"
  )), expected))
  test_counts <- build_count_matrix(list(c("DE", "DE", "FR"), c("DE", "US"),
                                        "US", c("SE", "CH"), character()))
  stopifnot(
    identical(country_to_iso2("KOREA"), "KR"),
    identical(country_to_iso2("South Korea"), "KR"),
    identical(country_to_iso2("North Korea"), "KP")
  )
  stopifnot(test_counts["DE", "DE"] == 2L, test_counts["US", "US"] == 2L,
            test_counts["DE", "FR"] == 1L, test_counts["DE", "US"] == 1L,
            test_counts["SE", "CH"] == 1L, nrow(edges_from_matrix(test_counts)) == 3L,
            !anyDuplicated(rownames(test_counts)), isSymmetric(test_counts))
  # Regresia Kosovo: aliasy sa zjednotia PRED pocitanim, nie az v grafe.
  kosovo_alias_tests <- c(
    "KOSOVO", "Kosovo", "kosovo", "Republic of Kosovo", "Kosovo Republic",
    "Kosova", "Republic of Kosova", "Kosove", "Republika e Kosov\u00ebs",
    "Republika Kosovo", "Kosovo*", "Kosovo (UNSCR 1244/1999)",
    "Kosovo (under UNSCR 1244/1999)", "XK", "XKX", "XXK"
  )
  stopifnot(
    identical(country_to_iso2(kosovo_alias_tests), rep("XK", length(kosovo_alias_tests))),
    identical(unname(NAME_LOOKUP["XK"]), "Kosovo"),
    identical(country_to_iso2(c("Serbia", "RS", "SRB")), rep("RS", 3L)),
    identical(country_to_iso2("NA"), "NA")
  )
  kosovo_counts <- build_count_matrix(lapply(c(
    "KOSOVO;Republic of Kosovo;XK;SERBIA;GERMANY",
    "Kosova;Germany", "XKX;Slovakia", "XXK;Serbia", "Kosovo"
  ), function(z) country_to_iso2(split_countries(z))))
  stopifnot(
    kosovo_counts["XK", "XK"] == 5L, kosovo_counts["RS", "RS"] == 2L,
    kosovo_counts["XK", "RS"] == 2L, kosovo_counts["XK", "DE"] == 2L,
    kosovo_counts["XK", "SK"] == 1L, isSymmetric(kosovo_counts),
    !anyDuplicated(rownames(kosovo_counts))
  )
  if (isTRUE(getOption("bibliometria.selftest.only", FALSE))) {
    message("V5 + KOSOVO: testy kodov, aliasov, jedinecnosti a bilateralneho pocitania presli.")
  } else {

    # ______________________________
    # 3. BALIKY
    # ______________________________
    required <- c("ggplot2", "openxlsx", "maps", "scales")
    missing <- required[!vapply(required, requireNamespace, logical(1), quietly = TRUE)]
    if (length(missing)) stop(
      'Chybaju baliky. Spustite: install.packages(c("',
      paste(missing, collapse = '", "'), '"))', call. = FALSE
    )
    if (utils::packageVersion("ggplot2") < "3.4.0") {
      stop('Aktualizujte ggplot2: install.packages("ggplot2")', call. = FALSE)
    }
    suppressPackageStartupMessages(library(ggplot2))

    require_bibliometrix <- function() {
      if (!requireNamespace("bibliometrix", quietly = TRUE)) {
        stop('Pre BibTeX alebo extrakciu afiliacii nainstalujte bibliometrix: install.packages("bibliometrix")',
             call. = FALSE)
      }
    }

    # ______________________________
    # VSTUPNY SUBOR A CESTA
    # ______________________________
    if (!is.character(INPUT_FILE) || length(INPUT_FILE) != 1L ||
        !nzchar(INPUT_FILE) || !file.exists(INPUT_FILE)) {
      message("Vyberte Web of Science BibTeX subor (.bib).")
      INPUT_FILE <- normalizePath(file.choose(), winslash = "/", mustWork = TRUE)
    }
    if (!grepl("\\.bib$", INPUT_FILE, ignore.case = TRUE)) {
      stop("Vybrany subor nema priponu .bib.", call. = FALSE)
    }
    INPUT_FILE <- normalizePath(INPUT_FILE, winslash = "/", mustWork = TRUE)
    OUTPUT_ROOT <- dirname(INPUT_FILE)
    FIG_DIR <- OUTPUT_ROOT
    OUT_DIR <- OUTPUT_ROOT
    out_png_sk <- file.path(FIG_DIR, "04_Spoluautorstvo_SK_4K.png")
    out_png_en <- file.path(FIG_DIR, "04_Coauthorship_EN_4K.png")
    out_xlsx <- file.path(OUT_DIR, "04_Matica_a_mapa_spoluautorstva.xlsx")
    options(bibliometria.wos_file = INPUT_FILE, bibliometria.wos_dir = OUTPUT_ROOT)

    message("Vstup: ", INPUT_FILE)
    require_bibliometrix()
    args <- list(file = INPUT_FILE, dbsource = "wos", format = "bibtex")
    if ("remove.duplicates" %in% names(formals(bibliometrix::convert2df))) {
      args$remove.duplicates <- FALSE
    }
    M <- do.call(bibliometrix::convert2df, args)
    if (!is.data.frame(M)) stop("Vstup musi obsahovat bibliograficky data.frame.", call. = FALSE)
    M <- as.data.frame(M, stringsAsFactors = FALSE)
    input_n <- nrow(M)
    yf <- intersect(c("PY", "Year", "YEAR"), names(M))
    if (!length(yf)) stop("V datach chyba rok PY / Year / YEAR.", call. = FALSE)
    years <- suppressWarnings(as.integer(gsub("[{}]", "", as.character(M[[yf[1L]]]))))
    valid_years <- years[!is.na(years)]
    if (!length(valid_years)) stop("Vo vstupnych datach sa nenasiel platny rok publikovania.", call. = FALSE)
    START_YEAR <- min(valid_years)
    END_YEAR <- max(valid_years)
    in_period <- !is.na(years)
    period_before_dedup <- sum(in_period)
    M <- M[in_period, , drop = FALSE]
    M$.__YEAR__ <- years[in_period]
    if (!nrow(M)) stop("Po kontrole rokov nezostali ziadne zaznamy.", call. = FALSE)

    # Deduplikacia len znamych UT. Chybajuce UT nikdy nesplynu do jedneho zaznamu.
    dup <- rep(FALSE, nrow(M))
    if ("UT" %in% names(M)) {
      ut <- toupper(trimws(as.character(M$UT)))
      known <- !is.na(ut) & nzchar(ut)
      dup[known] <- duplicated(ut[known])
    }
    duplicates_n <- sum(dup)
    M <- M[!dup, , drop = FALSE]
    period_n <- nrow(M)

    # AU1_CO je iba krajina prveho autora: NESMIE nahradzat vsetky afiliacie.
    present_country <- if ("AU_CO" %in% names(M))
      !is.na(M$AU_CO) & nzchar(trimws(as.character(M$AU_CO))) else rep(FALSE, nrow(M))
    if (any(!present_country) && "C1" %in% names(M)) {
      require_bibliometrix()
      tmp <- tryCatch(bibliometrix::metaTagExtraction(M, Field = "AU_CO", sep = ";"),
                      error = function(e) {
                        warning("Extrakcia AU_CO z C1: ", conditionMessage(e), call. = FALSE)
                        NULL
                      })
      if (!is.null(tmp) && "AU_CO" %in% names(tmp) && nrow(tmp) == nrow(M)) {
        if (!"AU_CO" %in% names(M)) M$AU_CO <- rep(NA_character_, nrow(M))
        M$AU_CO <- as.character(M$AU_CO)
        M$AU_CO[!present_country] <- as.character(tmp$AU_CO[!present_country])
      }
    }
    if (!"AU_CO" %in% names(M)) {
      stop("Chyba AU_CO aj uspesna extrakcia krajin z C1. Exportujte vsetky afiliacie z WoS.", call. = FALSE)
    }
    raw_country_list <- lapply(as.character(M$AU_CO), split_countries)
    raw_country_vector <- unlist(raw_country_list, use.names = FALSE)
    if (!length(raw_country_vector)) stop("Nenasli sa pouzitelne krajiny afiliacii.", call. = FALSE)
    raw_freq <- sort(table(raw_country_vector), decreasing = TRUE)
    alias_audit <- data.frame(
      Nazov_vo_vstupe = names(raw_freq), Pocet_vyskytov = as.integer(raw_freq),
      ISO2 = country_to_iso2(names(raw_freq)), stringsAsFactors = FALSE
    )
    alias_audit$Stat_SK <- unname(NAME_SK_LOOKUP[alias_audit$ISO2])
    alias_audit$Stat_EN <- unname(NAME_LOOKUP[alias_audit$ISO2])
    alias_audit$Poznamka <- ifelse(
      country_key(alias_audit$Nazov_vo_vstupe) == "KOREA",
      "Pracovne mapovane na KR (Juzna Korea); pri potrebe overit afiliacie C1.",
      ""
    )
    kosovo_rows <- which(alias_audit$ISO2 == "XK")
    alias_audit$Poznamka[kosovo_rows] <- KOSOVO_NOTE
    if (length(kosovo_rows)) message("KOSOVO -> XK: ", KOSOVO_NOTE)
    korea_hits <- sum(raw_freq[country_key(names(raw_freq)) == "KOREA"])
    if (length(korea_hits) && is.finite(korea_hits) && korea_hits > 0L) {
      message("UPOZORNENIE: KOREA -> KR (Juzna Korea); pocet vyskytov: ",
              korea_hits, ". Overte pripadne v stlpci C1 vstupu. ",
              "Podrobnosti v Exceli Kontrola_nazvov.")
    }
    unresolved <- alias_audit[is.na(alias_audit$ISO2), , drop = FALSE]
    if (nrow(unresolved)) {
      # Neodhadujeme a nezahadzujeme staty bez upozornenia.
      review_file <- file.path(OUT_DIR, "04_Kontrola_neznamych_krajin.xlsx")
      openxlsx::write.xlsx(list(Nerozpoznane = unresolved, Vsetky_nazvy = alias_audit),
                          file = review_file, overwrite = TRUE)
      stop("Nerozpoznane nazvy krajin: ", paste(unresolved$Nazov_vo_vstupe, collapse = "; "),
           "\nKontrola: ", review_file,
           "\nPo overeni doplnte aliasy do EXTRA_ALIASES; staty sa nesmu odhadovat podla prvych pismen.",
           call. = FALSE)
    }
    country_list <- lapply(raw_country_list, function(z) unique(country_to_iso2(z)))
    has_country <- lengths(country_list) > 0L
    missing_country_n <- sum(!has_country)
    valid_country_n <- sum(has_country)
    if (!valid_country_n) stop("Ziadne dokumenty nemaju rozpoznane krajiny.", call. = FALSE)

    # ______________________________
    # 5. POCITANIE NA KANONICKYCH ISO2
    # ______________________________
    counts <- build_count_matrix(country_list)
    stopifnot(!anyDuplicated(rownames(counts)), isSymmetric(counts))
    country_df <- data.frame(
      Skratka = rownames(counts),
      ISO3 = unname(ISO3_LOOKUP[rownames(counts)]),
      Stat_SK = unname(NAME_SK_LOOKUP[rownames(counts)]),
      Stat_EN = unname(NAME_LOOKUP[rownames(counts)]),
      Pocet_publikacii = as.integer(diag(counts)), stringsAsFactors = FALSE
    )
    country_df <- country_df[order(-country_df$Pocet_publikacii, country_df$Skratka), , drop = FALSE]
    country_df$Poradie <- seq_len(nrow(country_df))
    country_df$Podiel_percent <- 100 * country_df$Pocet_publikacii / valid_country_n
    country_df <- country_df[, c("Poradie", "Skratka", "ISO3", "Stat_SK", "Stat_EN",
                                 "Pocet_publikacii", "Podiel_percent")]
    top30 <- head(country_df, TOP_N_MATRIX)
    n_top <- nrow(top30)
    top_codes <- top30$Skratka
    stopifnot(n_top > 0L, !anyNA(top_codes), !anyDuplicated(top_codes))
    all_edges <- edges_from_matrix(counts)
    world_edges <- all_edges[
      all_edges$Skratka_1 %in% top_codes & all_edges$Skratka_2 %in% top_codes, , drop = FALSE
    ]

    # Matica sa vzdy vytvori ODZNOVA z opravenych dat, nie zo stareho mat_ord.
    mat <- counts[top_codes, top_codes, drop = FALSE]
    diag(mat) <- NA_integer_
    # Ako vo vzore: riadky zhora od najproduktivnejsej krajiny,
    # stlpce zlava od najmenej produktivnej z TOP 30. Prazdna antidiagonala.
    row_codes <- top_codes
    col_codes <- rev(top_codes)
    mat_ord <- mat[row_codes, col_codes, drop = FALSE]
    stopifnot(!anyDuplicated(rownames(mat_ord)), !anyDuplicated(colnames(mat_ord)))
    matrix_long <- expand.grid(
      Stat_riadok = row_codes, Stat_stlpec = col_codes,
      KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE
    )
    matrix_long$Spolocne_publikacie <- as.vector(mat_ord)
    matrix_long$Label <- ifelse(is.na(matrix_long$Spolocne_publikacie), "",
                                as.character(matrix_long$Spolocne_publikacie))
    matrix_long$Stat_riadok <- factor(matrix_long$Stat_riadok, levels = rev(row_codes))
    matrix_long$Stat_stlpec <- factor(matrix_long$Stat_stlpec, levels = col_codes)

    # ______________________________
    # 6. EUROPA: MAPA A NEZAVISLY VYBER TOP 30 VAZIEB
    # ______________________________
    # Body su reprezentacne kotvy krajin pre vykreslenie vazieb, nie polohy autorov.
    eu_coords_text <- "ISO2|x|y|dx|dy
AL|20.0|41.1|0.0|-0.8
AD|1.6|42.55|0.0|0.8
AM|44.5|40.3|-0.5|0.9
AT|14.0|47.6|1.3|0.4
AZ|47.5|40.4|0.7|-0.6
BY|28.0|53.5|0.0|0.9
BE|4.5|50.5|-1.5|-0.5
BA|17.8|44.2|-1.2|-0.6
BG|25.2|42.8|0.9|0.6
HR|16.2|45.2|-1.1|0.5
CY|33.3|35.0|0.0|0.8
CZ|15.3|49.8|0.3|0.7
DK|10.0|56.0|0.0|0.9
EE|25.8|58.7|0.0|0.9
FI|25.5|64.2|0.8|0.8
FR|2.5|46.6|-0.7|0.8
GE|43.5|42.0|0.5|0.8
DE|10.3|51.0|0.6|0.8
GR|23.0|38.9|1.1|-0.5
HU|19.2|47.1|1.2|0.6
IS|-18.5|65.0|0.0|0.8
IE|-8.0|53.3|-1.2|-0.1
IT|12.5|42.5|0.5|-0.8
LV|24.8|56.8|1.0|0.5
LI|9.55|47.15|1.0|-0.7
LT|24.0|55.2|0.0|-0.8
LU|6.1|49.7|0.0|-1.0
MT|14.4|35.9|0.0|-0.8
MD|28.5|47.0|1.1|0.1
MC|7.42|43.73|0.0|-0.8
ME|19.2|42.8|-0.7|-0.8
NL|5.4|52.2|-1.0|0.8
MK|21.7|41.6|0.9|-0.6
NO|9.0|61.3|-1.2|0.7
PL|19.4|52.2|0.0|0.9
PT|-8.1|39.5|-1.1|0.5
RO|25.0|45.8|0.5|0.8
RU|37.6|55.8|1.0|0.8
SM|12.45|43.94|1.0|0.5
RS|20.8|44.0|1.0|0.4
SK|19.4|48.7|0.9|0.6
SI|14.9|46.15|-0.5|-0.8
ES|-3.5|40.1|0.4|0.8
SE|15.5|62.3|0.7|0.8
CH|8.25|46.8|-0.8|-0.8
TR|35.0|39.0|0.5|0.8
UA|31.0|49.0|0.0|0.9
GB|-2.0|54.0|0.3|0.9
VA|12.45|41.9|-1.3|-0.6
XK|20.9|42.6|0.8|0.2"
    eu_nodes <- utils::read.table(text = eu_coords_text, sep = "|", header = TRUE,
                                  stringsAsFactors = FALSE, quote = "")
    names(eu_nodes)[1L] <- "Skratka"
    stopifnot(!anyDuplicated(eu_nodes$Skratka), "XK" %in% eu_nodes$Skratka,
              all(eu_nodes$Skratka %in% COUNTRY_DICT$ISO2))
    eu_nodes$ISO3 <- unname(ISO3_LOOKUP[eu_nodes$Skratka])
    eu_nodes$Stat_SK <- unname(NAME_SK_LOOKUP[eu_nodes$Skratka])
    eu_nodes$Stat_EN <- unname(NAME_LOOKUP[eu_nodes$Skratka])
    eu_nodes$Pocet_publikacii <- country_df$Pocet_publikacii[match(eu_nodes$Skratka, country_df$Skratka)]
    eu_nodes$Pocet_publikacii[is.na(eu_nodes$Pocet_publikacii)] <- 0L
    # Vsetky europske krajiny, NIE iba europska cast svetovej TOP 30.
    eu_edges <- all_edges[
      all_edges$Skratka_1 %in% eu_nodes$Skratka & all_edges$Skratka_2 %in% eu_nodes$Skratka,
      , drop = FALSE
    ]
    eu_edges <- head(eu_edges, TOP_LINKS_EU)
    eu_edges$Poradie <- seq_len(nrow(eu_edges))
    i1 <- match(eu_edges$Skratka_1, eu_nodes$Skratka)
    i2 <- match(eu_edges$Skratka_2, eu_nodes$Skratka)
    eu_edges$x1 <- eu_nodes$x[i1]; eu_edges$y1 <- eu_nodes$y[i1]
    eu_edges$x2 <- eu_nodes$x[i2]; eu_edges$y2 <- eu_nodes$y[i2]
    stopifnot(!anyNA(eu_edges[, c("x1", "y1", "x2", "y2")]))
    labelled_codes <- unique(c(eu_edges$Skratka_1, eu_edges$Skratka_2))
    if (!length(labelled_codes)) labelled_codes <- head(
      eu_nodes$Skratka[order(-eu_nodes$Pocet_publikacii)][
        eu_nodes$Pocet_publikacii[order(-eu_nodes$Pocet_publikacii)] > 0L
      ], 15L
    )
    label_nodes <- eu_nodes[eu_nodes$Skratka %in% labelled_codes, , drop = FALSE]

    # Join cez match zachovava poradie vrcholov polygonov. Neorezava sa
    # samotny zoznam vrcholov; hranice orezava az suradnicovy system grafu.
    # https://ggplot2.tidyverse.org/reference/map_data.html
    map_df <- ggplot2::map_data("world")
    # Aj polygon s region = "Kosovo" sa cez ten isty slovnik priradi ku XK.
    map_df$Skratka <- country_to_iso2(map_df$region)
    map_df$Pocet_publikacii <- eu_nodes$Pocet_publikacii[match(map_df$Skratka, eu_nodes$Skratka)]
    map_df <- map_df[order(map_df$order), , drop = FALSE]
    missing_polygons <- eu_nodes$Skratka[
      !eu_nodes$Skratka %in% unique(map_df$Skratka) & eu_nodes$Pocet_publikacii > 0L
    ]
    if (length(missing_polygons)) warning(
      "Mapovy podklad nema samostatny polygon pre: ", paste(missing_polygons, collapse = ", "),
      ". Ich publikacie a vazby ostavaju v datach; kotvy sa zobrazuju podla suradnic.", call. = FALSE
    )

    # ______________________________
    # 7. DVA PANELY
    # ______________________________
    legend_fill <- function() ggplot2::guide_colorbar(
      title.position = "top", title.hjust = 0.5,
      barwidth = grid::unit(48, "mm"), barheight = grid::unit(3, "mm")
    )
    map_max <- max(1, eu_nodes$Pocet_publikacii)
    map_plot <- ggplot2::ggplot() +
      ggplot2::geom_polygon(
        data = map_df, ggplot2::aes(long, lat, group = group, fill = Pocet_publikacii),
        color = "white", linewidth = 0.20
      ) +
      ggplot2::geom_curve(
        data = eu_edges, ggplot2::aes(x = x1, y = y1, xend = x2, yend = y2,
                                      linewidth = Spolocne_publikacie),
        color = COL_LINK, alpha = 0.52, curvature = 0.15, lineend = "round"
      ) +
      ggplot2::geom_point(
        data = label_nodes, ggplot2::aes(x, y),
        shape = 21, size = 2.3, stroke = 0.6, fill = "white", color = COL_LINK
      ) +
      ggplot2::geom_text(
        data = label_nodes, ggplot2::aes(x = x + dx, y = y + dy, label = Skratka),
        family = FONT_FAM, size = 3.2, fontface = "bold", color = COL_TEXT
      ) +
      ggplot2::scale_fill_gradientn(
        colours = PALETTE, limits = c(0, map_max), na.value = "#ECECEC",
        name = "Po\u010det publik\u00e1ci\u00ed"
      ) +
      ggplot2::scale_linewidth_continuous(
        range = c(0.25, 1.85), name = "Spolo\u010dn\u00e9 publik\u00e1cie"
      ) +
      ggplot2::coord_quickmap(xlim = EUROPE_X, ylim = EUROPE_Y, expand = FALSE) +
      ggplot2::labs(title = paste0("(a) Eur\u00f3pa: ", nrow(eu_edges), " najsilnej\u0161\u00edch v\u00e4zieb"),
                    subtitle = paste0(START_YEAR, "\u2013", END_YEAR)) +
      ggplot2::theme_void(base_family = FONT_FAM, base_size = FONT_SIZE) +
      ggplot2::theme(
        plot.title = ggplot2::element_text(face = "bold", size = 11, hjust = 0.5),
        plot.subtitle = ggplot2::element_text(size = 9, hjust = 0.5),
        legend.position = "bottom", legend.box = "vertical",
        legend.text = ggplot2::element_text(size = 8),
        legend.title = ggplot2::element_text(size = 9),
        plot.margin = ggplot2::margin(9, 5, 9, 7)
      ) +
      ggplot2::guides(fill = legend_fill(), linewidth = ggplot2::guide_legend(
        order = 2, title.position = "top", title.hjust = 0.5, nrow = 1
      ))

    max_collab <- suppressWarnings(max(matrix_long$Spolocne_publikacie, na.rm = TRUE))
    if (!is.finite(max_collab) || max_collab < 1) max_collab <- 1
    matrix_long$Text_color <- ifelse(
      !is.na(matrix_long$Spolocne_publikacie) &
        matrix_long$Spolocne_publikacie > 0.60 * max_collab, COL_TEXT, "white"
    )
    matrix_plot <- ggplot2::ggplot(matrix_long, ggplot2::aes(
      x = Stat_stlpec, y = Stat_riadok, fill = Spolocne_publikacie
    )) +
      ggplot2::geom_tile(color = "white", linewidth = 0.16) +
      ggplot2::geom_text(ggplot2::aes(label = Label, color = Text_color),
                         family = FONT_FAM, size = if (n_top > 20) 2.0 else 2.8) +
      ggplot2::scale_color_identity() +
      ggplot2::scale_fill_gradientn(
        colours = PALETTE, na.value = "white", limits = c(0, max_collab),
        name = "Spolo\u010dn\u00e9 publik\u00e1cie"
      ) +
      ggplot2::scale_x_discrete(expand = ggplot2::expansion(add = 0)) +
      ggplot2::scale_y_discrete(expand = ggplot2::expansion(add = 0)) +
      ggplot2::coord_fixed() +
      ggplot2::labs(title = paste0("(b) Svet: matica spoluautorstva TOP ", n_top),
                    subtitle = "Krajiny zoraden\u00e9 pod\u013ea po\u010dtu publik\u00e1ci\u00ed", x = NULL, y = NULL) +
      ggplot2::theme_minimal(base_family = FONT_FAM, base_size = FONT_SIZE) +
      ggplot2::theme(
        plot.title = ggplot2::element_text(face = "bold", size = 11, hjust = 0.5),
        plot.subtitle = ggplot2::element_text(size = 9, hjust = 0.5),
        panel.grid = ggplot2::element_blank(),
        axis.text.x = ggplot2::element_text(angle = 55, hjust = 1, vjust = 1, size = 8, color = COL_TEXT),
        axis.text.y = ggplot2::element_text(size = 8, color = COL_TEXT),
        legend.position = "bottom", legend.text = ggplot2::element_text(size = 8),
        legend.title = ggplot2::element_text(size = 9),
        plot.margin = ggplot2::margin(9, 8, 9, 4)
      ) + ggplot2::guides(fill = legend_fill())

    map_plot_en <- map_plot +
      ggplot2::scale_fill_gradientn(
        colours = PALETTE, limits = c(0, map_max), na.value = "#ECECEC",
        name = "Number of publications"
      ) +
      ggplot2::scale_linewidth_continuous(
        range = c(0.25, 1.85), name = "Co-authored publications"
      ) +
      ggplot2::labs(
        title = paste0("(a) Europe: ", nrow(eu_edges), " strongest links"),
        subtitle = paste0(START_YEAR, "–", END_YEAR)
      )

    matrix_plot_en <- matrix_plot +
      ggplot2::scale_fill_gradientn(
        colours = PALETTE, na.value = "white", limits = c(0, max_collab),
        name = "Co-authored publications"
      ) +
      ggplot2::labs(
        title = paste0("(b) World: TOP ", n_top, " co-authorship matrix"),
        subtitle = "Countries ranked by number of publications", x = NULL, y = NULL
      )

    # ______________________________
    # EXCEL
    # ______________________________
    counters <- data.frame(
      Ukazovatel = c("Vstupne zaznamy", "V obdobi pred deduplikaciou UT", "Odstranene duplicitne UT",
                      "Dokumenty v analyzovanom obdobi po deduplikacii", "Dokumenty s rozpoznanou krajinou",
                      "Dokumenty bez krajiny", "Pocet krajin a uzemi", "Krajiny v matici", "Vazby na mape"),
      Hodnota = c(input_n, period_before_dedup, duplicates_n, period_n, valid_country_n,
                  missing_country_n, nrow(country_df), n_top, nrow(eu_edges))
    )
    summary_df <- data.frame(
      Parameter = c("Vstup", "MD5 vstupu", "Obdobie", "Datum spracovania", "Vyber temy",
                    "Typy dokumentov", "Pocitanie krajin", "Spoluautorstvo", "TOP 30 pre maticu",
                    "Vyber mapovych vazieb", "Zhody poctov", "Diagonala matice", "Zjednotenie",
                    "Nezname krajiny", "Pravidlo pre KOREA", "Pravidlo pre KOSOVO", "Percentualny podiel", "Europa - rozsah", "Geografia",
                    "Kotvy na mape", "Chybajuce polygony", "Zdroj kodov", "Dokumentacia mapy"),
      Hodnota = c(
        INPUT_FILE, unname(tools::md5sum(INPUT_FILE)), paste0(START_YEAR, "-", END_YEAR),
        as.character(Sys.Date()), "Tema je urcena vstupnym WoS vyhladavanim; skript ju znovu nefiltruje.",
        "Zachovane vsetky typy dokumentov zo vstupu.",
        "Full counting: stat/uzemie je na jednej publikacii zapocitane najviac raz.",
        "Bunka i,j = pocet roznych dokumentov s oboma krajinami i a j; nie pocet dvojic autorov.",
        "Podla poctu publikacii, nie sily spoluprace. Pri zhode rozhoduje ISO2 abecedne.",
        "Najsilnejsich najviac 30 dvojic medzi vsetkymi krajinami z definovaneho europskeho rozsahu.",
        "Pri zhode vazieb rozhoduje Skratka_1, potom Skratka_2 abecedne.",
        "Prazdna: nejde o medzistatnu spolupracu. Nuly mimo diagonaly zostavaju nulami.",
        "Nazvy bez ohladu na velkost pismen; Anglicko, Skotsko, Wales a Severne Irsko sa zjednocuju na GB.",
        "Ziadne odhady prvych dvoch pismen; nezname nazvy zastavia vypocet a vytvoria kontrolny XLSX.",
        "Zapis KOREA sa pracovne zaraduje do KR (Juzna Korea); pri nejasnosti skontrolujte adresy C1. North Korea ostava KP.",
        KOSOVO_NOTE,
        "Menovatel = dokumenty s aspon jednou rozpoznanou krajinou. Sucet podielov moze prevysit 100 %.",
        paste(eu_nodes$Skratka, collapse = ", "),
        paste0("Sucasny podklad maps; nevyjadruje historicke zmeny hranic v obdobi ", START_YEAR, "-", END_YEAR, "."),
        "Reprezentacne body krajin pre vizualizaciu; nie geolokacie autorov alebo pracovisk.",
        if (length(missing_polygons)) paste(missing_polygons, collapse = ", ") else "Ziadne pri krajinach s publikaciami.",
        paste("ISO 3166-1: https://www.iso.org/iso-3166-country-codes.html ;",
              "rozsirenie Kosovo (XK): https://dd.eionet.europa.eu/vocabularyconcept/eurostat/geo/XK/view"),
        "https://ggplot2.tidyverse.org/reference/map_data.html"
      ), stringsAsFactors = FALSE
    )
    mat_export <- data.frame(ISO2 = row_codes, mat_ord, check.names = FALSE, row.names = NULL)
    format_edges <- function(z) {
      data.frame(
        Poradie = seq_len(nrow(z)),
        ISO2_1 = z$Skratka_1, ISO3_1 = unname(ISO3_LOOKUP[z$Skratka_1]),
        Stat_SK_1 = unname(NAME_SK_LOOKUP[z$Skratka_1]),
        Stat_EN_1 = unname(NAME_LOOKUP[z$Skratka_1]),
        ISO2_2 = z$Skratka_2, ISO3_2 = unname(ISO3_LOOKUP[z$Skratka_2]),
        Stat_SK_2 = unname(NAME_SK_LOOKUP[z$Skratka_2]),
        Stat_EN_2 = unname(NAME_LOOKUP[z$Skratka_2]),
        Spolocne_publikacie = z$Spolocne_publikacie,
        stringsAsFactors = FALSE
      )
    }
    wb <- openxlsx::createWorkbook()
    openxlsx::modifyBaseFont(wb, fontSize = 11, fontName = FONT_FAM)
    header_style <- openxlsx::createStyle(
      fontName = FONT_FAM, fontSize = 11, textDecoration = "bold", fontColour = "#FFFFFF",
      fgFill = "#16296B", halign = "center", valign = "center", wrapText = TRUE,
      border = "Bottom", borderColour = "#B8C8DB"
    )
    add_sheet <- function(name, data, widths = NULL, filter = TRUE) {
      openxlsx::addWorksheet(wb, name, gridLines = FALSE)
      openxlsx::writeData(wb, name, data, keepNA = FALSE, withFilter = filter && nrow(data) > 0L)
      openxlsx::addStyle(wb, name, header_style, rows = 1, cols = seq_len(ncol(data)), gridExpand = TRUE)
      openxlsx::setRowHeights(wb, name, rows = 1, heights = 32)
      openxlsx::setColWidths(wb, name, cols = seq_len(ncol(data)),
                             widths = if (is.null(widths)) 16 else widths)
      openxlsx::freezePane(wb, name, firstRow = TRUE)
    }
    add_sheet("Sumar", summary_df, c(29, 100), FALSE)
    openxlsx::addStyle(wb, "Sumar", openxlsx::createStyle(wrapText = TRUE, valign = "center"),
                       rows = seq_len(nrow(summary_df)) + 1L, cols = 2, gridExpand = TRUE)
    openxlsx::setRowHeights(wb, "Sumar", rows = seq_len(nrow(summary_df)) + 1L,
                           heights = pmax(30, ceiling(nchar(summary_df$Hodnota) / 85) * 16 + 8))
    add_sheet("Kontroly", counters, c(48, 18), FALSE)
    add_sheet("Top30_staty_svet", top30, c(9, 10, 10, 32, 32, 20, 19))
    add_sheet("Vsetky_staty", country_df, c(9, 10, 10, 32, 32, 20, 19))
    add_sheet("Slovnik_krajin", setNames(COUNTRY_DICT[, c("ISO2", "ISO3", "Stat_SK", "Stat")], c("ISO2", "ISO3", "Stat_SK", "Stat_EN")),
              c(10, 10, 34, 34))
    # Odvodene podiely ako Excel vzorce, kontrolny menovatel je cislo v B6.
    for (sn in c("Top30_staty_svet", "Vsetky_staty")) {
      nr <- if (sn == "Top30_staty_svet") nrow(top30) else nrow(country_df)
      rr <- seq_len(nr) + 1L
      for (r in rr) openxlsx::writeFormula(wb, sn,
        x = sprintf("100*F%d/Kontroly!$B$6", r), startCol = 7L, startRow = r
      )
      openxlsx::addStyle(wb, sn, openxlsx::createStyle(numFmt = '0.00" %"'),
                         rows = rr, cols = 7, gridExpand = TRUE, stack = TRUE)
    }
    add_sheet("Matica_spoluautorstva", mat_export, c(10, rep(7, n_top)), FALSE)
    openxlsx::freezePane(wb, "Matica_spoluautorstva", firstActiveRow = 2, firstActiveCol = 2)
    openxlsx::addStyle(wb, "Matica_spoluautorstva", openxlsx::createStyle(halign = "center", numFmt = "0"),
                       rows = seq_len(n_top) + 1L, cols = seq_len(n_top) + 1L, gridExpand = TRUE)
    add_sheet("Hrany_svet_top30", format_edges(world_edges), c(9, 10, 10, 29, 29, 10, 10, 29, 29, 23))
    add_sheet("EU_top30_vazieb_mapa", format_edges(eu_edges), c(9, 10, 10, 29, 29, 10, 10, 29, 29, 23))
    add_sheet("EU_staty_na_mape", eu_nodes[, c("Skratka", "ISO3", "Stat_SK", "Stat_EN",
                                                "Pocet_publikacii", "x", "y")],
              c(10, 10, 32, 32, 22, 15, 15))
    add_sheet("Kontrola_nazvov", alias_audit, c(43, 20, 10, 32, 32, 70))
    missing_docs <- M[!has_country, intersect(c("UT", "PY", "TI", "AU_CO"), names(M)), drop = FALSE]
    if (nrow(missing_docs) && ncol(missing_docs)) add_sheet("Dokumenty_bez_krajiny", missing_docs)
    tryCatch(openxlsx::saveWorkbook(wb, out_xlsx, overwrite = TRUE), error = function(e) {
      stop("Excel sa nepodarilo ulozit. Zavrite otvoreny XLSX a overte prava k priecinku.\n",
           conditionMessage(e), call. = FALSE)
    })

    # ______________________________
    # EXPORT 4K PNG
    # ______________________________
    save_combined_png <- function(map_object, matrix_object, filename) {
      png_args <- list(filename = filename, width = FIG_W, height = FIG_H,
                       units = "px", res = DPI, bg = "white")
      if (isTRUE(capabilities("cairo"))) png_args$type <- "cairo"
      if (.Platform$OS.type == "windows") {
        try(do.call(grDevices::windowsFonts,
                    setNames(list(grDevices::windowsFont(FONT_FAM)), FONT_FAM)), silent = TRUE)
      }
      do.call(grDevices::png, png_args)
      on.exit(grDevices::dev.off(), add = TRUE)
      grid::grid.newpage()
      grid::pushViewport(grid::viewport(layout = grid::grid.layout(
        nrow = 1, ncol = 2, widths = grid::unit(c(1, 1), "null")
      )))
      print(map_object, vp = grid::viewport(layout.pos.row = 1, layout.pos.col = 1))
      print(matrix_object, vp = grid::viewport(layout.pos.row = 1, layout.pos.col = 2))
      grid::upViewport()
    }

    save_combined_png(map_plot, matrix_plot, out_png_sk)
    save_combined_png(map_plot_en, matrix_plot_en, out_png_en)

    message("\nHotovo. Dokumenty ", START_YEAR, "-", END_YEAR, ": ", period_n,
            "; s rozpoznanou krajinou: ", valid_country_n,
            "; rozne krajiny/uzemia: ", nrow(country_df))
    message("Matica: ", n_top, " x ", n_top, "; vazby na mape Europy: ", nrow(eu_edges))
    message("SK PNG: ", out_png_sk)
    message("EN PNG: ", out_png_en)
    message("Excel: ", out_xlsx)
    invisible(list(top30 = top30, matica = mat_ord, EU_vazby = eu_edges,
                   kontroly = counters, png_sk = out_png_sk, png_en = out_png_en, xlsx = out_xlsx))
  }
})
