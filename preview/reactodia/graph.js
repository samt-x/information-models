import { DataFactory, Parser, Store } from 'n3';

const { namedNode } = DataFactory;
const owl = 'http://www.w3.org/2002/07/owl#';
const type = namedNode('http://www.w3.org/1999/02/22-rdf-syntax-ns#type');
const subclass = namedNode('http://www.w3.org/2000/01/rdf-schema#subClassOf');

export async function loadGraph(files, signal) {
  const graph = new Store();
  for (const file of files) {
    const path = file.split('/').map(encodeURIComponent).join('/');
    const response = await fetch('../linkml/' + path, { signal });
    if (!response.ok) throw new Error(`Kunne ikke laste ${file} (HTTP ${response.status}).`);
    graph.addQuads(new Parser({ format: 'Turtle', baseIRI: response.url }).parse(await response.text()));
  }

  const classes = graph.getSubjects(type, namedNode(owl + 'Class'), null)
    .filter(term => term.termType === 'NamedNode');

  // Vis en OWL-verdirestriksjon som en navngitt kant fra klassen til målklassen.
  for (const { subject, object } of graph.getQuads(null, subclass, null, null)) {
    if (!graph.countQuads(object, type, namedNode(owl + 'Restriction'), null)) continue;
    const [property] = graph.getObjects(object, namedNode(owl + 'onProperty'), null);
    if (property?.termType !== 'NamedNode') continue;
    for (const target of graph.getObjects(object, namedNode(owl + 'allValuesFrom'), null)) {
      if (graph.countQuads(target, type, namedNode(owl + 'Class'), null)) {
        graph.addQuad(subject, property, target);
      }
    }
  }

  // Åpne et lesbart utsnitt av modellen. Resten er tilgjengelig i klasselisten og søket.
  const focus = classes.find(c => c.value === 'https://samt-bu.no/models/opplaering/Deltaker')
    ?? classes.find(c => c.value === 'https://samt-bu.no/models/kjerne/Rolle')
    ?? classes[0];
  const initial = new Set();
  if (focus) {
    initial.add(focus.value);
    for (const target of graph.getObjects(focus, null, null)) {
      if (target.termType === 'NamedNode' && graph.countQuads(target, type, namedNode(owl + 'Class'), null)) {
        initial.add(target.value);
      }
    }
  }
  return { graph, initial };
}
