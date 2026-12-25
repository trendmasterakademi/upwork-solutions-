/* oxlint-disable react/only-export-components */
import { StrictMode } from 'react';
import { renderToString } from 'react-dom/server';
import App from './App.tsx';
import {
  CANONICAL_ORIGIN,
  LASTMOD_DATE,
  VALID_ROUTES,
  NOT_FOUND_META,
  LEGACY_301_REDIRECTS,
  LEGACY_410_PATTERNS,
  LEGACY_410_QUERY_KEYS,
  getRouteMeta,
  type SeoRouteMeta,
} from './routeConfig.ts';
import { generateRouteSchemaGraph, type SchemaGraphResult } from './schema/schemaGraph.ts';

export function renderRoute(routePath: string): {
  html: string;
  meta: SeoRouteMeta;
  schemaGraph: SchemaGraphResult;
} {
  const meta = getRouteMeta(routePath);
  const schemaGraph = generateRouteSchemaGraph(routePath);
  const html = renderToString(
    <StrictMode>
      <App initialPath={routePath} />
    </StrictMode>
  );
  return { html, meta, schemaGraph };
}

export {
  CANONICAL_ORIGIN,
  LASTMOD_DATE,
  VALID_ROUTES,
  NOT_FOUND_META,
  LEGACY_301_REDIRECTS,
  LEGACY_410_PATTERNS,
  LEGACY_410_QUERY_KEYS,
  generateRouteSchemaGraph,
};
