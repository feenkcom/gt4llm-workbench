"Builds a workbench image: loads the Tonel export named by the environment variable GTL_WORKBENCH_EXPORT (a folder with
the packages of the baseline BaselineOfGt4LlmWorkbench and the baseline itself, as export.st writes it) into a GT image that is NOT the one in use, runs
every non-live example of the baseline's packages (each failing one on a line 'example failed Class>>selector | the first
line of its failure'), enables the workbench from the next start (GtLWorkbenchActivation enableAtNextStart: the build
image itself never takes the lease of a root), saves and quits. Before and after the load it stops and forgets a
workbench an earlier version left in the image. It loads every package of the export in one MCMultiPackageLoader, with
an empty snapshot of the former package Gt4Llm-Workbench-Session when the image has it, then drops the pragmas of the
classes the load made obsolete from the pragma cache (else lists collected from pragmas, such as the file formats and the
home cards, hold the old methods too). It names the workbench classes through Smalltalk at:, so a GT image without
the workbench compiles it. Run it on a copy of a GT installation, never on an image a user has open:
	GTL_WORKBENCH_EXPORT=/path/to/export ./GlamorousToolkit.app/Contents/MacOS/GlamorousToolkit-cli --interactive GlamorousToolkit.image st build-workbench-image.st
(macOS) or, on Linux,
	GTL_WORKBENCH_EXPORT=/path/to/export ./bin/GlamorousToolkit-cli --interactive GlamorousToolkit.image st build-workbench-image.st
Keep --interactive: the world it opens takes the host of the run, and a world saved from a headless run has a Morphic
window host, so the saved image opens with no window.
When GTL_WORKBENCH_LEPITER names a Lepiter database folder (lepiter of a gt4llm-workbench checkout), it is registered
as GtLWorkbenchLepiterRegistration registers it: added to the image's logical database and to the image's own
pharo-local/lepiter/logical-database.properties (relative to the image directory when the folder is inside it), once,
so that the workbench agent's skill page is found by its title after every start.
It prints its progress as lines starting with 'final: ' on stdout."
(Smalltalk globals includesKey: #GtLFinalImageSaving) ifFalse: [
	Smalltalk globals at: #GtLFinalImageSaving put: true.
	[ | out forget dir loader result loaded |
	  loaded := false.
	  out := [ :m | Stdio stdout nextPutAll: 'final: ' , m asString; lf; flush ].
	  forget := [ | aReport |
		aReport := String new writeStream.
		(Smalltalk at: #GtLWorkbench ifAbsent: [ nil ]) ifNotNil: [ :aClass |
			(aClass classPool at: #Default ifAbsent: [ nil ]) ifNotNil: [ :aWorkbench |
				aReport nextPutAll: 'default workbench: lease '.
				[ aReport print: ((aWorkbench instVarNamed: 'lease') ifNotNil: [ :aLease | aLease state ]) ] on: Error do: [ :e | aReport print: e ].
				[ (aWorkbench instVarNamed: ((aWorkbench class allInstVarNames includes: 'workbenchToolsService') ifTrue: [ 'workbenchToolsService' ] ifFalse: [ 'managerService' ])) ifNotNil: [ :aService | | aServer |
					aServer := aService instVarNamed: 'server'.
					aReport nextPutAll: ', workbench tools service running '; print: aServer isRunning.
					aServer stop ] ] on: Error do: [ :e | out value: 'workbench tools service stop ' , e printString ].
				[ (aWorkbench instVarNamed: 'monitor') ifNotNil: [ :aMonitor |
					aReport nextPutAll: ', monitor running '; print: aMonitor isRunning.
					aMonitor stop ] ] on: Error do: [ :e | out value: 'monitor stop ' , e printString ].
				[ (aWorkbench instVarNamed: 'lease') ifNotNil: [ :aLease | aLease release ] ] on: Error do: [ :e | out value: 'lease release ' , e printString ] ].
			aClass classPool at: #Default put: nil ].
		(Smalltalk at: #GtLWorkbenchActivation ifAbsent: [ nil ]) ifNotNil: [ :aClass |
			(aClass class hasInstVarNamed: 'default') ifTrue: [
				aReport nextPutAll: '; activation (old shape) '; print: (aClass instVarNamed: #default) notNil.
				aClass instVarNamed: #default put: nil ].
			(aClass class hasInstVarNamed: 'enablement') ifTrue: [
				(aClass instVarNamed: #enablement) ifNotNil: [ :anEnablement |
					aReport nextPutAll: '; activation made '; print: (anEnablement instVarNamed: #activation) notNil.
					anEnablement instVarNamed: #activation put: nil ] ] ].
		aReport contents ].
	  [ out value: 'before the load, stopped and forgotten: ' , forget value ] on: Error do: [ :e | out value: 'FAILED forget ' , e printString ].
	  (Delay forSeconds: 5) wait.
	  [ | names |
	    dir := (Smalltalk os environment at: 'GTL_WORKBENCH_EXPORT' ifAbsent: [ self error: 'set GTL_WORKBENCH_EXPORT to the Tonel export to load' ]) asFileReference.
	    dir exists ifFalse: [ self error: 'no export at ' , dir fullName ].
	    loader := MCMultiPackageLoader new.
	    names := ((dir children select: [ :each | each isDirectory and: [ (each / 'package.st') exists ] ]) collect: [ :each | each basename ]) asSortedCollection asArray.
	    (names includes: 'BaselineOfGt4LlmWorkbench') ifFalse: [ self error: 'the export at ' , dir fullName , ' has no BaselineOfGt4LlmWorkbench: export it with export.st' ].
	    names do: [ :aName |
		  loader updatePackage: (MCPackage named: aName) withSnapshot: (TonelReader on: dir fileName: aName) snapshot ].
	    (PackageOrganizer default packageNamed: 'Gt4Llm-Workbench-Session' ifAbsent: [ nil ])
		  ifNotNil: [ loader updatePackage: (MCPackage named: 'Gt4Llm-Workbench-Session') withSnapshot: MCSnapshot empty ].
	    [ loader load ] on: Warning do: [ :w | out value: 'warning ' , w messageText asString. w resume ].
	    loaded := true.
	    out value: 'obsolete pragmas dropped ' , (Pragma pragmaCache inject: 0 into: [ :aSum :thePragmas | | theObsolete |
			theObsolete := thePragmas select: [ :each | each methodClass instanceSide isObsolete ].
			theObsolete do: [ :each | thePragmas remove: each ].
			aSum + theObsolete size ]) printString.
	    out value: 'loaded: classes ' , (names collect: [ :n | n -> (PackageOrganizer default packageNamed: n) definedClasses size ]) asArray printString ]
		on: Error do: [ :e | out value: 'FAILED load ' , e printString ].
	  [ out value: 'after the load (migrated): enabled ' , (Smalltalk at: #GtLWorkbenchActivation) isEnabled printString , ', startup handler registered ' , (SessionManager default hasRegistered: #GtLWorkbenchActivation) printString ]
		on: Error do: [ :e | out value: 'FAILED migration check ' , e printString ].
	  [ out value: 'saved home cards subscribed: ' , ((Smalltalk at: #GtLWorkbenchHomeCardElement) allInstances
			do: [ :each | each listenToActivationsOf: (Smalltalk at: #GtLWorkbenchActivation) announcer ]) size printString ]
		on: Error do: [ :e | out value: 'FAILED cards ' , e printString ].
	  [ (Smalltalk os environment at: 'GTL_WORKBENCH_LEPITER' ifAbsent: [ nil ]) ifNotNil: [ :aPath | | aRegistration |
			aRegistration := ((Smalltalk at: #GtLWorkbenchLepiterRegistration)
				directory: aPath asFileReference
				logicalDatabase: LeDatabasesRegistry defaultLogicalDatabase
				imageDirectory: FileLocator imageDirectory) register.
			aRegistration database ifNil: [ self error: aRegistration outcome ].
			out value: 'lepiter ' , aRegistration outcome , ', ' , aRegistration database pageCount printString , ' pages, properties ' , LeDatabasesRegistry defaultLogicalDatabase properties localFile fullName ] ]
		on: Error do: [ :e | out value: 'FAILED lepiter ' , e printString ].
	  [ | failing firstLine |
	    failing := OrderedCollection new.
	    firstLine := [ :anError | [ (anError messageText asString lines ifEmpty: [ #('') ]) first ] on: Error do: [ '?' ] ].
	    result := (((((((Smalltalk at: #BaselineOfGt4LlmWorkbench) project version packages collect: [ :each | each name ]) flatCollect: [ :aName | (PackageOrganizer default packageNamed: aName ifAbsent: [ nil ]) ifNil: [ #() ] ifNotNil: [ :aPackage | aPackage definedClasses ] ]) select: [ :c | (c name endsWith: 'Examples') and: [ (c name includesSubstring: 'Live') not ] ]) collect: [ :c | c name ]) asSortedCollection asArray) collect: [ :c |
			| r | r := (Smalltalk at: c) gtExamples collect: [ :e |
				[ | aResult |
				  aResult := e run.
				  aResult isSuccess ifFalse: [ failing add: c , '>>' , e selector , ' | ' , (firstLine value: aResult returnValueOrExampleException) ].
				  aResult isSuccess ]
					on: Error do: [ :x | failing add: c , '>>' , e selector , ' | ' , (firstLine value: x). false ] ].
			c , ' ' , (r select: [ :x | x ]) size printString , '/' , r size printString ]).
	    out value: 'examples ' , result printString. out value: 'examples failing classes ' , (result reject: [ :x | | p | p := (x substrings: ' ') last substrings: '/'. p first = p last ]) printString.
	    failing do: [ :each | out value: 'example failed ' , each ] ] on: Error do: [ :e | out value: 'FAILED examples ' , e printString ].
	  [ out value: 'after the examples, stopped and forgotten: ' , forget value ] on: Error do: [ :e | out value: 'FAILED forget ' , e printString ].
	  GtWorld allInstances isEmpty ifTrue: [ GtWorld openDefault. (Delay forSeconds: 10) wait ].
	  out value: 'worlds ' , GtWorld allInstances size printString.
	  [ (Smalltalk at: #GtLWorkbenchActivation) enableAtNextStart.
	    out value: 'workbench enabled at the next start: enabled ' , (Smalltalk at: #GtLWorkbenchActivation) isEnabled printString , ', waits for the next start ' , (Smalltalk at: #GtLWorkbenchActivation) enablement waitsForTheNextStart printString , ', startup handler registered ' , (SessionManager default hasRegistered: #GtLWorkbenchActivation) printString , ', activation made now ' , ((Smalltalk at: #GtLWorkbenchActivation) enablement instVarNamed: #activation) notNil printString ] on: Error do: [ :e | out value: 'FAILED enable ' , e printString ].
	  (Delay forSeconds: 3) wait.
	  Smalltalk globals removeKey: #GtLFinalImageSaving ifAbsent: [ ].
	  loaded
		ifTrue: [ out value: 'saving'.
			Smalltalk snapshot: true andQuit: true ]
		ifFalse: [ out value: 'not saved: the load failed'.
			Smalltalk snapshot: false andQuit: true ] ] forkAt: Processor userBackgroundPriority ]
