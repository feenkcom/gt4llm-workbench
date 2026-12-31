"Runs the view check of the workbench (GtLViewCheckExamples>>#checkEveryView: every view of the workbench packages on the objects the fixtures' examples answer) in a protected fork and writes '{{OUT}}': a first line 'view check: N problems', the wall time, then each problem (the views that failed, and each difference between an exact list and what the check found). With RENDER=all every view is rendered on every object too (GtLViewCheckExamples>>#checkEveryViewRenderingEverything, about a quarter of an hour), else it takes about a minute. Poll the file. OUT must be an absolute path in an existing folder; a failure of the run itself writes 'view check: failed: ' and the error to OUT, and to the Transcript. Refuses to start while an example run (runall or runlist) is in progress: the marker file example-run.marker next to the image, stale after 90 minutes."
| out marker renderAll |
((FileSystem disk pathFromString: '{{OUT}}') isAbsolute and: [ '{{OUT}}' asFileReference parent exists ])
	ifFalse: [ ^ 'refused: OUT must be an absolute path in an existing folder: {{OUT}}' ].
marker := FileLocator imageDirectory asFileReference / 'example-run.marker'.
(marker exists and: [ (DateAndTime now - marker modificationTime) < 90 minutes ])
	ifTrue: [ ^ 'refused: another example run is in progress: ' , marker contents ].
marker ensureDelete; writeStreamDo: [ :s | s nextPutAll: 'viewcheck {{OUT}} started ' , DateAndTime now printString ].
renderAll := '{{RENDER}}' = 'all'.
out := '{{OUT}}' asFileReference.
out ensureDelete.
[ [ [ | started anExamples aCheck theProblems |
  started := DateAndTime now.
  anExamples := (Smalltalk at: #GtLViewCheckExamples) new.
  aCheck := renderAll
		ifTrue: [ anExamples checkEveryViewRenderingEverything ]
		ifFalse: [ anExamples checkEveryView ].
  theProblems := anExamples problemsOf: aCheck.
  out writeStreamDo: [ :s |
	s nextPutAll: 'view check: ' , theProblems size printString , ' problems' , (renderAll ifTrue: [ ', every view rendered on every object' ] ifFalse: [ '' ]); lf.
	s nextPutAll: 'wall ' , (DateAndTime now - started) asSeconds printString , ' s, started ' , started printString; lf.
	theProblems do: [ :each | s nextPutAll: each withUnixLineEndings; lf ] ] ]
	on: Error do: [ :e |
		[ out writeStreamDo: [ :s | s truncate; nextPutAll: 'view check: failed: ' , e printString; lf ] ]
			on: Error do: [ :e2 | Transcript show: 'GtL view check {{OUT}}: not written ' , e2 printString; cr ].
		Transcript show: 'GtL view check {{OUT}}: OUTER ' , e printString; cr ] ]
		ensure: [ [ marker ensureDelete ] on: Error do: [ :e | Transcript show: 'GtL view check: marker not deleted ' , e printString; cr ] ] ] forkAt: 20 named: 'GtL workbench view check'.
'started'
