import React, { useState } from 'react';
import { createRoot } from 'react-dom/client';
import {
  ClassicWorkspace, createWorkspace, defineLayoutWorker, RdfDataProvider,
  useLoadedWorkspace, useWorker, WorkspaceProvider,
} from '@reactodia/workspace';
import { SemanticTypeStyles } from '@reactodia/workspace/legacy-styles';
import { loadGraph } from './graph.js';

const layouts = defineLayoutWorker(() => new Worker(
  new URL('@reactodia/workspace/layout.worker', import.meta.url)
));

function Diagram({ files }) {
  const { defaultLayout } = useWorker(layouts);
  const [workspace] = useState(() => createWorkspace({
    defaultLayout, defaultLanguage: 'nb', typeStyleResolver: SemanticTypeStyles,
  }));
  const { onMount } = useLoadedWorkspace(async ({ context, signal }) => {
    const { graph, initial } = await loadGraph(files, signal);
    const provider = new RdfDataProvider({
      acceptBlankNodes: false, labelPredicate: 'http://purl.org/dc/terms/title',
    });
    provider.addGraph(graph);
    const { model } = context;
    await model.importLayout({ dataProvider: provider, signal });
    model.setLinkVisibility('http://www.w3.org/2004/02/skos/core#exactMatch', 'hidden');
    for (const iri of initial) model.createElement(iri);
    await model.requestData();
    await context.performLayout({ signal, animate: false, zoomToFit: true });
  }, [files]);

  return <WorkspaceProvider workspace={workspace} onMount={onMount}>
    <ClassicWorkspace style={{ height: '100%' }}
      leftColumn={{ defaultSize: 245, defaultCollapsed: window.innerWidth < 700 }} />
  </WorkspaceProvider>;
}

const root = createRoot(document.getElementById('root'));
async function openWorkspace() {
  const response = await fetch('../linkml/models.txt');
  if (!response.ok) throw new Error(`Kunne ikke hente modellisten (HTTP ${response.status}).`);
  const models = (await response.text()).trim().split('\n').filter(Boolean);
  const selected = new URLSearchParams(location.search).get('model') || '';
  if (!models.length || (selected && !models.includes(selected))) {
    throw new Error('Fant ingen publisert modell for denne adressen.');
  }
  const files = selected ? [selected] : models;
  root.render(<>
    <header>
      <a href="../linkml/">LinkML-dokumentasjon</a>
      <label>Modell <select value={selected} onChange={event => {
        const url = new URL(location.href);
        url.search = event.target.value ? new URLSearchParams({ model: event.target.value }) : '';
        location.assign(url);
      }}>
        <option value="">Alle modeller</option>
        {models.map(file => <option key={file} value={file}>{file.replace(/\.owl\.ttl$/, '')}</option>)}
      </select></label>
    </header>
    <main><Diagram files={files} /></main>
  </>);
}

root.render(<p role="status">Laster modellene …</p>);
openWorkspace().catch(error => root.render(<p role="alert">{error.message} <a href="../linkml/">Til dokumentasjonen</a></p>));
