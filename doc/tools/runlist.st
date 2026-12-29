"Runs the examples listed in '{{LIST}}' (one Class>>selector or Class>>#selector, or Class class>>selector, per line) and writes '{{OUT}}': one line per example, the line of the list then ok, ERROR with the error (also for a class or method that is not there) or the failure and the GtL frames, then a last line with the wall time. Poll the file. OUT must be an absolute path in an existing folder and LIST an existing file; both are checked, and LIST read, before the fork; a failure of the run itself goes to the Transcript, never to OUT. Refuses to start while another run (runall or runlist) is in progress: the marker file example-run.marker next to the image, stale after 90 minutes."
| out marker list theLines |
((FileSystem disk pathFromString: '{{OUT}}') isAbsolute and: [ '{{OUT}}' asFileReference parent exists ])
	ifFalse: [ ^ 'refused: OUT must be an absolute path in an existing folder: {{OUT}}' ].
list := '{{LIST}}' asFileReference.
list exists ifFalse: [ ^ 'refused: no LIST file ' , list fullName ].
theLines := list contents lines reject: [ :l | l isEmpty ].
marker := FileLocator imageDirectory asFileReference / 'example-run.marker'.
(marker exists and: [ (DateAndTime now - marker modificationTime) < 90 minutes ])
	ifTrue: [ ^ 'refused: another example run is in progress: ' , marker contents ].
marker ensureDelete; writeStreamDo: [ :s | s nextPutAll: 'runlist {{OUT}} started ' , DateAndTime now printString ].
out := '{{OUT}}' asFileReference.
out ensureDelete.
[ [ [ | lines started |
  started := DateAndTime now.
  lines := OrderedCollection new.
  theLines do: [ :l | | parts className r |
	parts := l substrings: '>'.
	className := parts first trimBoth.
	r := [ | aClass |
		aClass := Smalltalk at: (className copyReplaceAll: ' class' with: '') asSymbol.
		(className endsWith: ' class') ifTrue: [ aClass := aClass class ].
		(aClass >> (parts last trimBoth copyReplaceAll: '#' with: '') asSymbol) gtExample run ] on: Error do: [ :x | x ].
	lines add: l , ': ' , ([ (r isKindOf: Exception)
		ifTrue: [ 'ERROR ' , r printString ]
		ifFalse: [ r isSuccess ifTrue: [ 'ok' ] ifFalse: [ | x | x := r returnValueOrExampleException. x printString , ' | ' , ([ ((x signalerContext stack first: 8) select: [ :c | c printString includesSubstring: 'GtL' ]) printString ] on: Error do: [ :e | '' ]) ] ] ] on: Error do: [ :e | 'diag failed ' , e printString ]) ].
  lines add: 'wall ' , (DateAndTime now - started) asSeconds printString , ' s, started ' , started printString.
  out writeStreamDo: [ :s | lines do: [ :l | s nextPutAll: l; lf ] ] ]
	on: Error do: [ :e | Transcript show: 'GtL example list run {{OUT}}: OUTER ' , e printString; cr ] ]
		ensure: [ [ marker ensureDelete ] on: Error do: [ :e | Transcript show: 'GtL example list run: marker not deleted ' , e printString; cr ] ] ] forkAt: 20 named: 'GtL workbench example list'.
'started'
