"Runs every example of the workbench's packages but the live ones (<noTest>), as the loaded baseline BaselineOfGt4LlmWorkbench lists them (a listed package that is not loaded, such as the optional Gt4Llm-Workbench-Requirements, is left out), in a protected fork; writes '{{OUT}}': first line total N failures M, second line the wall time and the number of live examples left out, then one failing Class>>selector | failure text per line. Poll the file ('{{OUT}}.progress' names the example that runs). OUT must be an absolute path in an existing folder; a failure of the run itself goes to the Transcript, never to OUT. Refuses to start while another run (runall or runlist) is in progress: the marker file example-run.marker next to the image, stale after 90 minutes; refuses without the baseline."
| out classes prog marker baseline |
baseline := Smalltalk globals at: #BaselineOfGt4LlmWorkbench ifAbsent: [ ^ 'refused: BaselineOfGt4LlmWorkbench is not loaded; it lists the packages whose examples run' ].
((FileSystem disk pathFromString: '{{OUT}}') isAbsolute and: [ '{{OUT}}' asFileReference parent exists ])
	ifFalse: [ ^ 'refused: OUT must be an absolute path in an existing folder: {{OUT}}' ].
marker := FileLocator imageDirectory asFileReference / 'example-run.marker'.
(marker exists and: [ (DateAndTime now - marker modificationTime) < 90 minutes ])
	ifTrue: [ ^ 'refused: another example run is in progress: ' , marker contents ].
marker ensureDelete; writeStreamDo: [ :s | s nextPutAll: 'runall {{OUT}} started ' , DateAndTime now printString ].
out := '{{OUT}}' asFileReference.
out ensureDelete. prog := ('{{OUT}}' , '.progress') asFileReference.
classes := ((baseline project version packages collect: [ :each | each name ]) flatCollect: [ :aName | (PackageOrganizer default packageNamed: aName ifAbsent: [ nil ]) ifNil: [ #() ] ifNotNil: [ :aPackage | aPackage definedClasses ] ])
	select: [ :c | c gtExamples notEmpty ].
[ [ [ | failures total live started |
  started := DateAndTime now.
  failures := OrderedCollection new. total := 0. live := 0.
  (classes asSortedCollection: [ :a :b | a name < b name ]) do: [ :c |
	c gtExamples do: [ :e | e hasNoTestPragma ifTrue: [ live := live + 1 ] ifFalse: [ | r |
		total := total + 1. prog ensureDelete; writeStreamDo: [ :ps | ps nextPutAll: c name , '>>' , e selector ].
		r := [ e run ] on: Error do: [ :x | x ].
		((r isKindOf: Exception) or: [ r isSuccess not ]) ifTrue: [ failures add: c name , '>>' , e selector , ' | ' , ([ ' ' join: ((r isKindOf: Exception) ifTrue: [ r messageText ] ifFalse: [ r returnValueOrExampleException messageText ]) asString lines ] on: Error do: [ :x | '?' ]) ] ] ] ].
  out writeStreamDo: [ :s | s nextPutAll: 'total ' , total printString , ' failures ' , failures size printString; lf.
	s nextPutAll: 'wall ' , (DateAndTime now - started) asSeconds printString , ' s, started ' , started printString , ', live examples left out ' , live printString; lf.
	failures do: [ :f | s nextPutAll: f; lf ] ] ] on: Error do: [ :e | Transcript show: 'GtL example run {{OUT}}: OUTER ' , e printString; cr ] ]
		ensure: [ [ marker ensureDelete ] on: Error do: [ :e | Transcript show: 'GtL example run: marker not deleted ' , e printString; cr ] ] ] forkAt: 20 named: 'GtL workbench examples'.
'started ' , classes size printString
