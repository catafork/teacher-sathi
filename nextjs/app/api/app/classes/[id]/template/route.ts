import { fail, json, saveTemplate, teacherOf, teachesClass, templatePhoto, validBox } from "@/lib/app-api";

const classIdOf = async (params: Promise<{ id: string }>) => {
  const id = Number((await params).id);
  return Number.isInteger(id) && id > 0 ? id : null;
};

/** The class's reference photo (JPEG). The boxes come with the sync. */
export async function GET(request: Request, { params }: RouteContext<"/api/app/classes/[id]/template">) {
  const t = await teacherOf(request);
  if (t instanceof Response) return t;
  const id = await classIdOf(params);
  if (!id || !teachesClass(t, id)) return fail(404, "You do not teach this class.");
  const photo = await templatePhoto(id);
  if (!photo) return fail(404, "This class has no answer sheet setup yet.");
  return new Response(new Uint8Array(photo), { headers: { "Content-Type": "image/jpeg", "Cache-Control": "private, no-store" } });
}

/** Saves the class's answer sheet setup: { photo: base64 JPEG, marksBox, rollBox, nameBox }. */
export async function PUT(request: Request, { params }: RouteContext<"/api/app/classes/[id]/template">) {
  const t = await teacherOf(request);
  if (t instanceof Response) return t;
  const id = await classIdOf(params);
  if (!id || !teachesClass(t, id)) return fail(404, "You do not teach this class.");
  const body = await request.json().catch(() => null);
  const photo = typeof body?.photo === "string" ? Buffer.from(body.photo, "base64") : null;
  if (!photo || photo.length < 1000 || photo[0] !== 0xff || photo[1] !== 0xd8) return fail(400, "The photo must be a JPEG.");
  if (photo.length > 5_000_000) return fail(413, "The photo is too large; the app sends at most 5 MB.");
  const marksBox = validBox(body.marksBox), rollBox = validBox(body.rollBox), nameBox = validBox(body.nameBox);
  if (!marksBox || !rollBox || !nameBox) return fail(400, "Each box must be four numbers from 0 to 1.");
  const updatedAt = await saveTemplate(t, id, photo, { marksBox, rollBox, nameBox });
  return json({ updatedAt: updatedAt.getTime(), by: t.name });
}