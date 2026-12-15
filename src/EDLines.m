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
