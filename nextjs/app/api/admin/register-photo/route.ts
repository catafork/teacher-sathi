import { currentUser } from "@/lib/dal";
import { readRegisterPhoto, ReaderUnavailable } from "@/lib/reader";

/** A full register page can take Claude a minute or more. */
export const maxDuration = 120;

const fail = (status: number, error: string) => Response.json({ error }, { status });

/**
 * Reads one photo of a class register, sent as the raw JPEG body (the browser
 * shrinks it first). Answers { students: [{ roll, name, sure }], note }.
 * Nothing is saved here: the admin checks the list, then saves it as usual.
 */
export async function POST(request: Request) {
  const u = await currentUser();
  if (!u) return fail(401, "Log in again.");
  if (u.role !== "admin") return fail(403, "Only the school's admin can add students.");
  const photo = Buffer.from(await request.arrayBuffer());
  if (photo.length < 1000 || photo[0] !== 0xff || photo[1] !== 0xd8) return fail(400, "That is not a JPEG photo.");
  if (photo.length > 4_000_000) return fail(413, "That photo is too big. Try a smaller one.");
  try {
    return Response.json(await readRegisterPhoto(photo));
  } catch (e) {
    if (e instanceof ReaderUnavailable) {
      const why = {
        "not-set-up": "Reading photos is not set up on the school server yet (it needs a Gemini or Claude key). Until then, import an Excel or CSV file.",
        busy: "Reading is busy right now. Try again in a minute.",
        declined: "This photo could not be read. Try a clearer photo of the register page.",
      }[e.kind];
      return fail(503, why);
    }
    console.error("register photo:", e);
    return fail(502, "The photo could not be read. Try again.");
  }
}