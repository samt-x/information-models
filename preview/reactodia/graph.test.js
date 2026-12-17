import assert from 'node:assert/strict';
import test from 'node:test';
import { loadGraph } from './graph.js';

test('OWL-restriksjoner gir diagramkanter mellom klasser', async t => {
  const ns = 'https://samt-bu.no/models/opplaering/';
  t.mock.method(globalThis, 'fetch', async () => new Response(`
    @prefix : <${ns}> .
    @prefix owl: <http://www.w3.org/2002/07/owl#> .
    @prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .
    <https://samt-bu.no/models/kjerne/Rolle> a owl:Class .
    :Deltaker a owl:Class ; rdfs:subClassOf
      [ a owl:Restriction ; owl:onProperty :oppnar ; owl:allValuesFrom :Resultat ],
      [ a owl:Restriction ; owl:onProperty :navn ; owl:allValuesFrom rdfs:Literal ] .
    :Resultat a owl:Class .
  `));

  const { graph, initial } = await loadGraph(['opplaring.owl.ttl']);
  assert.deepEqual(initial, new Set([ns + 'Deltaker', ns + 'Resultat']));
  assert.equal(graph.countQuads(ns + 'Deltaker', ns + 'oppnar', ns + 'Resultat', null), 1);
  assert.equal(graph.countQuads(ns + 'Deltaker', ns + 'navn', null, null), 0);
});

test('Kjernemodellen åpner på Rolle selv om en annen klasse står først', async t => {
  const ns = 'https://samt-bu.no/models/kjerne/';
  t.mock.method(globalThis, 'fetch', async () => new Response(`
    @prefix : <${ns}> .
    @prefix owl: <http://www.w3.org/2002/07/owl#> .
    :Adresse a owl:Class .
    :Rolle a owl:Class .
  `));

  const { initial } = await loadGraph(['kjerne.owl.ttl']);
  assert.deepEqual(initial, new Set([ns + 'Rolle']));
});
