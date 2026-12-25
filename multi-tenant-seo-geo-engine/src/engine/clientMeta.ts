import { getRouteMeta } from './routeConfig.ts';
import { generateRouteSchemaGraph } from './schema/schemaGraph.ts';

export function updateDocumentSeoMeta(pathname: string): void {
  if (typeof document === 'undefined') return;

  const meta = getRouteMeta(pathname);
  document.title = meta.title;

  let descMeta = document.querySelector('meta[name="description"]');
  if (!descMeta) {
    descMeta = document.createElement('meta');
    descMeta.setAttribute('name', 'description');
    document.head.appendChild(descMeta);
  }
  descMeta.setAttribute('content', meta.description);

  let canonicalLink = document.querySelector('link[rel="canonical"]');
  if (!canonicalLink) {
    canonicalLink = document.createElement('link');
    canonicalLink.setAttribute('rel', 'canonical');
    document.head.appendChild(canonicalLink);
  }
  canonicalLink.setAttribute('href', meta.canonical);

  const schemaGraph = generateRouteSchemaGraph(pathname);
  let schemaScript = document.getElementById('schema-graph');
  if (!schemaScript) {
    schemaScript = document.createElement('script');
    schemaScript.setAttribute('type', 'application/ld+json');
    schemaScript.setAttribute('id', 'schema-graph');
    document.head.appendChild(schemaScript);
  }
  schemaScript.textContent = JSON.stringify(schemaGraph, null, 2);
}
