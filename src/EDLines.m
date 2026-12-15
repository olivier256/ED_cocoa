/*
 * ED pour macOS : comptage des lignes.
 * Le texte est lu par morceaux de 4096 caracteres : rapide meme sur
 * plusieurs megaoctets.
 */
#import "EDLines.h"

#define CHUNK 4096

NSUInteger ed_count_lf(NSString *s, NSUInteger a, NSUInteger b)
{
    unichar buf[CHUNK];
    NSUInteger n = 0, len = s.length, k, i;

    if (b > len) b = len;
    while (a < b) {
        k = b - a;
        if (k > CHUNK) k = CHUNK;
        [s getCharacters:buf range:NSMakeRange(a, k)];
        for (i = 0; i < k; i++)
            if (buf[i] == '\n') n++;
        a += k;
    }
    return n;
}

NSUInteger ed_line_start(NSString *s, NSUInteger n)
{
    unichar buf[CHUNK];
    NSUInteger a = 0, len = s.length, k, i;

    if (n <= 1) return 0;
    n--;                                /* nombre de LF a franchir */
    while (a < len) {
        k = len - a;
        if (k > CHUNK) k = CHUNK;
        [s getCharacters:buf range:NSMakeRange(a, k)];
        for (i = 0; i < k; i++)
            if (buf[i] == '\n' && --n == 0)
                return a + i + 1;
        a += k;
    }
    return len;
}

NSString *ed_to_lf(NSString *s)
{
    if ([s rangeOfString:@"\r"].location == NSNotFound) return s;
    s = [s stringByReplacingOccurrencesOfString:@"\r\n" withString:@"\n"];
    return [s stringByReplacingOccurrencesOfString:@"\r" withString:@"\n"];
}

static int is_space(unichar c)
{
    return c == ' ' || c == '\t' || c == '\n' || c == '\r' || c == '\f' ||
           c == '\v' || c == 0x00A0 || c == 0x2028 || c == 0x2029 ||
           c == 0x202F || c == 0x3000 || (c >= 0x2000 && c <= 0x200A);
}

void ed_count(NSString *s, NSRange r, NSUInteger *words, NSUInteger *chars,
              NSUInteger *lfs)
{
    unichar buf[CHUNK];
    NSUInteger a = r.location, b = NSMaxRange(r), k, i;
    NSUInteger w = 0, n = 0, l = 0;
    int in = 0;
    unichar c;

    if (b > s.length) b = s.length;
    while (a < b) {
        k = b - a;
        if (k > CHUNK) k = CHUNK;
        [s getCharacters:buf range:NSMakeRange(a, k)];
        for (i = 0; i < k; i++) {
            c = buf[i];
            if (c >= 0xDC00 && c <= 0xDFFF) continue;   /* 2e moitie d'une paire */
            n++;
            if (c == '\n') l++;
            if (is_space(c))
                in = 0;
            else if (!in) {
                in = 1;
                w++;
            }
        }
        a += k;
    }
    if (words) *words = w;
    if (chars) *chars = n;
    if (lfs)   *lfs = l;
}

NSString *ed_num(NSUInteger n)
{
    NSString *d = [NSString stringWithFormat:@"%lu", (unsigned long)n];
    NSMutableString *s = [NSMutableString string];
    NSUInteger i, len = d.length;

    for (i = 0; i < len; i++) {
        if (i > 0 && (len - i) % 3 == 0) [s appendString:@" "];
        [s appendFormat:@"%C", [d characterAtIndex:i]];
    }
    return s;
}
