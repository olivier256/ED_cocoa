/*
 * ED pour macOS : une seule fenetre.
 */
#import "EDDocumentController.h"
#import "EDDocument.h"

typedef void (^EDNext)(BOOL ok);

@implementation EDDocumentController

/* Ferme le document ouvert s'il y en a un, puis next(YES) ; next(NO) si annule */
- (void)closeCurrentThen:(EDNext)next
{
    NSDocument *cur = self.documents.firstObject;

    if (!cur) {
        next(YES);
        return;
    }
    _replacing = YES;
    [cur canCloseDocumentWithDelegate:self
                  shouldCloseSelector:@selector(document:shouldClose:contextInfo:)
                          contextInfo:(__bridge_retained void *)[next copy]];
}

- (void)document:(NSDocument *)d shouldClose:(BOOL)ok contextInfo:(void *)ctx
{
    EDNext next = (__bridge_transfer EDNext)ctx;

    if (ok) [d close];
    next(ok);
}

- (void)done
{
    _replacing = NO;
}

- (void)newDocument:(id)sender
{
    [self closeCurrentThen:^(BOOL ok) {
        if (ok) [super newDocument:sender];
        [self done];
    }];
}

- (void)openDocumentWithContentsOfURL:(NSURL *)url display:(BOOL)display
                    completionHandler:(void (^)(NSDocument *, BOOL, NSError *))h
{
    NSDocument *cur = self.documents.firstObject;
    NSError *err;

    if (!cur || [cur.fileURL isEqual:url]) {
        [super openDocumentWithContentsOfURL:url display:display completionHandler:h];
        return;
    }

    /* Fichier illisible : on garde le document en cours */
    err = [EDDocument checkURL:url];
    if (err) {
        h(nil, NO, err);
        return;
    }

    [self closeCurrentThen:^(BOOL ok) {
        if (!ok) {
            [self done];
            h(nil, NO, [NSError errorWithDomain:NSCocoaErrorDomain
                                           code:NSUserCancelledError userInfo:nil]);
            return;
        }
        [super openDocumentWithContentsOfURL:url display:display
                           completionHandler:^(NSDocument *d, BOOL already, NSError *e) {
            if (!d) [self openUntitledDocumentAndDisplay:YES error:NULL];
            [self done];
            h(d, already, e);
        }];
    }];
}

@end
