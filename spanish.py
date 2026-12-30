"""What the words of Spanish have that is not in its dictionary, for dictionary.py: verbs with pronouns, diminutives and the like."""
import re

# Written together, although they are several words, and mistakes that would look like another word.
FIXED = {
    "esque": "es que", "aveces": "a veces", "eveces": "a veces", "osea": "o sea", "talvez": "tal vez", "porfavor": "por favor",
    "enserio": "en serio", "derepente": "de repente", "almenos": "al menos", "asique": "así que", "nose": "no sé", "atravez": "a través",
    "aver": "a ver", "ami": "a mí", "deacuerdo": "de acuerdo", "enves": "en vez", "encambio": "en cambio", "haci": "así", "hize": "hice", "hizistes": "hiciste",
    "nesecito": "necesito", "haiga": "haya", "aya": "haya",
}
# As it is said in America, or taken from other languages.
KNOWN = set("""video videos super master distro distros codec codecs palta paltas causa roche chamba chévere porfa finde peli pelis tele profe
    compu celu insta tmb tmbn ntp wey pata patas jato chela chelas""".split())
PRONOUNS = r"(?:me|te|se|nos)?(?:lo|la|los|las|le|les)|(?:me|te|se|nos)"
ACCENTS = str.maketrans("aeiou", "áéíóú")


def stressed(stem):
    """With the accent that it gets when a pronoun follows: "recuerda" is "recuérda"."""
    groups = list(re.finditer(r"[aeiou]+", stem.replace("qu", "q_").replace("gue", "g_e").replace("gui", "g_i")))
    if len(groups) < 2:
        return stem
    group = groups[-2]
    strong = [i for i in range(group.start(), group.end()) if stem[i] in "aeo"]
    place = strong[-1] if strong else group.end() - 1
    return stem[:place] + stem[place].translate(ACCENTS) + stem[place + 1:]


def check(word, folded, find):
    """What the word should be: the same if it is right, or None if there is nothing to say about it. word is in lower case, and find gives
    the ways of writing something without accents, with the most common first."""
    if word in FIXED:
        return FIXED[word]
    if word in KNOWN:
        return word
    pronouns = re.fullmatch(rf"(.{{2,}}?)({PRONOUNS})", folded)
    if pronouns:
        stem, ending = pronouns.groups()
        # An order, or what ends in -ando, -iendo or -ar.
        if re.search(r"[aeiou]$|[aeiou]r$|^(haz|pon|ten|ven|di|sal|dar|ver)$", stem) and find(stem):
            has_accent = word != folded
            needs = re.search(r"[aeiou]$", stem) or len(re.findall("me|te|se|nos|l[aeo]s?", ending)) > 1
            return word if has_accent or not needs else stressed(stem) + ending
    small = re.fullmatch(r"(.{2,}?)c?(it|isim)([oa])s?", folded)
    if small and any(find(small[1] + end) for end in ("o", "a", "e", "")):
        return word.replace("isim", "ísim") if small[2] == "isim" else word
    if folded.endswith("ias") and (one := find(folded[:-1])):
        return one[0] + "s"
    # "subire", "confundi"
    if re.search(r"[aei]re$", word) and find(word[:-1]):
        return word[:-1] + "é"
    if word.endswith("i") and find(word + "r"):
        return word[:-1] + "í"
    if folded.endswith("s") and (one := find(folded[:-1])) and word[:-1] in one:
        return word
    prefix = re.fullmatch(r"(re|des|pre|super|auto|sub|anti|multi|mini)(.{4,})", folded)
    if prefix and (one := find(prefix[2])) and word[len(prefix[1]):] in one:
        return word
    return None
