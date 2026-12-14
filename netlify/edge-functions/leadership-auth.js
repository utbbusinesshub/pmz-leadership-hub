export default async (request, context) => {
  const password = Netlify.env.get("PMZ_PASSWORD");
  if (!password) return new Response("Leadership access is not configured.", { status: 503, headers: { "cache-control": "no-store" } });
  const authorization = request.headers.get("authorization") || "";
  let username = "", supplied = "";
  if (authorization.startsWith("Basic ")) {
    try {
      const decoded = atob(authorization.slice(6));
      const split = decoded.indexOf(":");
      if (split >= 0) { username = decoded.slice(0, split); supplied = decoded.slice(split + 1); }
    } catch {}
  }
  if (username !== "PMZ" || supplied !== password) {
    return new Response("Authentication required.", { status: 401, headers: {
      "www-authenticate": 'Basic realm="PMZ R4/R5 Leadership Center", charset="UTF-8"',
      "cache-control": "no-store",
      "content-type": "text/plain; charset=utf-8"
    }});
  }
  return context.next();
};
export const config = { path: ["/leadership.html", "/leadership/", "/leadership/*"] };