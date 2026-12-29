import assert from 'node:assert/strict'
import test from 'node:test'
import { featureTableProblems, fileListProblems, listedNames, sectionOf } from './doc-lists.mjs'

const TREE = ['Sources/', '  Api.swift       the calls', '                  and more about them', '  Inside/', '    Tree/         reads', '      Reader.swift  the reader', '    Web/          pages', 'Tests/'].join('\n')
const section = `\n\`\`\`text\n${TREE}\n\`\`\`\n`
const list = { readme: 'R.md', heading: '## Layout', base: 'a', covers: ['a/Sources', 'a/Tests'] }
const files = ['a/Sources/Api.swift', 'a/Sources/Inside/Tree/Reader.swift', 'a/Sources/Inside/Web/Page.swift', 'a/Tests/ApiTests.swift', 'a/Package.swift', 'b/Other.swift']
const messages = (...args) => fileListProblems(...args).map((p) => p.message)

test('a section ends at the next heading of its level', () => {
  assert.equal(sectionOf('## A\none\n### B\ntwo\n## C\nthree', '## A'), 'one\n### B\ntwo')
  assert.equal(sectionOf('## A\none', '## B'), null)
})

test('a tree is read by how far its lines are moved in, and a line that goes on is no name', () => {
  assert.deepEqual(listedNames(section), ['Sources', 'Sources/Api.swift', 'Sources/Inside', 'Sources/Inside/Tree', 'Sources/Inside/Tree/Reader.swift', 'Sources/Inside/Web', 'Tests'])
})

test('a table is read by its first column, several names in one row too', () => {
  assert.deepEqual(listedNames('| File in `the_package` | What |\n| --- | --- |\n| `a.dart`, `b.dart` | See `c.dart` |\n| `internal/web/` | Pages |'), ['a.dart', 'b.dart', 'internal/web'])
})

test('a list with every file is right, and a folder listed alone stands for all in it', () => {
  assert.deepEqual(messages(list, section, files), [])
})

test('a new file, and one in a new folder, have to be listed', () => {
  const found = messages(list, section, [...files, 'a/Sources/Inside/Tree/Place.swift', 'a/Sources/Inside/New/A.swift'])
  assert.equal(found.length, 2)
  assert.match(found[0], /does not list a\/Sources\/Inside\/Tree\/Place\.swift/)
  assert.match(found[1], /does not list a\/Sources\/Inside\/New\/A\.swift/)
})

test('a file that is gone may not stay in a list, and nor may its section go', () => {
  assert.match(messages(list, section, files.filter((f) => !f.endsWith('Reader.swift')))[0], /lists a\/Sources\/Inside\/Tree, which is not there/)
  assert.match(messages(list, null, files)[0], /is gone/)
})

test('a table of features says what a feature is, not how far it is built', () => {
  const row = (text) => featureTableProblems('index.md', `| [009](/features/009-uikit) | ${text} |`).length
  for (const text of ['UIKit: screens built with UIKit, in code or storyboards', 'Screens an app built, replayed', 'Web views: recorded with rrweb in the page'])
    assert.equal(row(text), 0, text)
  for (const text of ['Letters. Planned, not built', 'Screens. Built on the desktop', 'Built, not published', 'One recording. Drafted, partly built', 'Keys. Built with blank keys', 'On Android, and on iOS without Compose so far'])
    assert.equal(row(text), 1, text)
})
