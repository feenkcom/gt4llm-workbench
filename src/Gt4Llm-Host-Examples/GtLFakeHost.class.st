"
I am a host for examples: the system of a real host, with every effect faked in memory and recorded.

{{gtMethod:GtLFakeHost class>>#on:}} takes a host of a system ({{gtMethod:GtLHost class>>#macOS}}, linux or windows), whose name, capabilities, case rule and pure services I keep: the shell, the layout, the account, the terminals and the commands of the files service. I never let that host change anything. What changes the world I fake:
- processes: {{gtClass:GtLFakeProcesses}}, or a processes service of an example's own (on:processes:)
- files: a memory file system ({{gtMethod:GtLFakeHost>>#fileSystem}}) with the roots downloads, images, journals, sessions and logs
- downloads of the URLs I serve ({{gtMethod:GtLFakeHost>>#serve:at:}}), unpacks of a fake archive (a JSON object of file names and contents) that can wait on a semaphore or fail after some files, programs taken away (withoutProgram:) and the free space

I record my calls as reads and changes ({{gtMethod:GtLFakeHost>>#calls}}, {{gtMethod:GtLFakeHost>>#changes}}), each with the native command my system would run for it where it has one, so an example sees what the same intent becomes on macOS, Linux and Windows. A change my system has not built is refused by the host's rule before it is recorded, and my read-only copy ({{gtMethod:GtLHost>>#asReadOnly}}) refuses every change; its processes service is a copy of mine on the same processes.

The examples of this package and of the packages built on this one run on me, directly or through a subclass.

{{gtExample:GtLHostExamples>>#eachHostRendersTheSameIntentAsItsOwnCommand|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLFakeHost',
	#superclass : 'GtLHost',
	#instVars : [
		'systemHost',
		'calls',
		'servedUrls',
		'unpackGate',
		'failUnpackAfter',
		'occupiedPorts',
		'fakeProcesses',
		'fileSystem',
		'missingPrograms',
		'freeBytes'
	],
	#category : 'Gt4Llm-Host-Examples-Support',
	#package : 'Gt4Llm-Host-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLFakeHost class >> on: aHost [
	^ self on: aHost processes: GtLFakeProcesses new
]

{ #category : 'instance creation' }
GtLFakeHost class >> on: aHost processes: aProcessService [
	"aProcessService fakes the processes of aHost's system: GtLFakeProcesses, or an example's own (the workbench's GtLFakeWorkbenchProcesses)."

	^ self new setSystemHost: aHost processes: aProcessService
]

{ #category : 'accessing' }
GtLFakeHost >> architecture [
	^ systemHost architecture
]

{ #category : 'locations' }
GtLFakeHost >> bytesIn: aLocation [
	"Read in the image (GtLFileService>>#bytesIn:): my files are in memory."

	self
		record: 'read'
		intent: #bytesIn
		with: {aLocation printString}.
	^ GtLFileService new bytesIn: (self fileAt: aLocation)
]

{ #category : 'accessing' }
GtLFakeHost >> calls [
	^ calls
]

{ #category : 'capabilities' }
GtLFakeHost >> capabilities [
	^ systemHost capabilities
]

{ #category : 'changing' }
GtLFakeHost >> change: anIntent do: aBlock [
	^ self change: anIntent with: #() do: aBlock
]

{ #category : 'changing' }
GtLFakeHost >> change: anIntent with: theArguments do: aBlock [
	"theArguments, or a block that answers them, are read only once the change is allowed."

	self isReadOnly
		ifTrue: [ ^ GtLSideEffectWhilePlanning signal: anIntent , ' asked of a read-only host' ].
	self refuseUnless: anIntent.
	self record: 'change' intent: anIntent with: theArguments value.
	^ aBlock value
]

{ #category : 'accessing' }
GtLFakeHost >> changes [
	^ calls select: [ :each | (each at: 'kind') = 'change' ]
]

{ #category : 'locations' }
GtLFakeHost >> childNamesOf: aLocation [
	self record: 'read' intent: #list with: {aLocation printString}.
	^ super childNamesOf: aLocation
]

{ #category : 'locations' }
GtLFakeHost >> contentsOf: aLocation [
	self
		record: 'read'
		intent: #readFile
		with: {aLocation printString}.
	^ super contentsOf: aLocation
]

{ #category : 'locations' }
GtLFakeHost >> copyFile: aLocation to: anotherLocation [
	^ self
		change: #copyFile
		with: {aLocation printString.
				anotherLocation printString}
		do: [ | aFile |
			aFile := self fileAt: anotherLocation.
			aFile parent ensureCreateDirectory.
			(self fileAt: aLocation) copyTo: aFile.
			aFile ]
]

{ #category : 'locations' }
GtLFakeHost >> deleteTree: aLocation [
	^ self
		change: #deleteTree
		with: {aLocation printString}
		do: [ GtLSafeDeletion new
				deleteTree: (self fileAt: aLocation);
				yourself ]
]

{ #category : 'locations' }
GtLFakeHost >> download: aUrl to: aLocation [
	^ self
		change: #downloadFile
		with: {aUrl.
				aLocation printString}
		do: [ | aFile |
			aFile := self fileAt: aLocation.
			aFile parent ensureCreateDirectory.
			aFile
				ensureDelete;
				writeStreamDo: [ :s | s nextPutAll: (servedUrls at: aUrl ifAbsent: [ self error: 'not found: ' , aUrl ]) ] ]
]

{ #category : 'locations' }
GtLFakeHost >> ensureFolder: aLocation [
	^ self
		change: #ensureFolder
		with: {aLocation printString}
		do: [ (self fileAt: aLocation) ensureCreateDirectory ]
]

{ #category : 'locations' }
GtLFakeHost >> exists: aLocation [
	self record: 'read' intent: #exists with: {aLocation printString}.
	^ (self fileAt: aLocation) exists
]

{ #category : 'scripting' }
GtLFakeHost >> failUnpackAfter: anInteger [
	failUnpackAfter := anInteger
]

{ #category : 'accessing' }
GtLFakeHost >> fileSystem [
	^ fileSystem
]

{ #category : 'private' }
GtLFakeHost >> filesIn: aFolder [
	^ aFolder children asSortedCollection: [ :a :b | a basename < b basename ]
]

{ #category : 'scripting' }
GtLFakeHost >> freeBytes: anInteger [
	freeBytes := anInteger
]

{ #category : 'locations' }
GtLFakeHost >> freeBytesAt: aFileOrLocation [
	"What an example gave (freeBytes:), else 100 GiB: the free space of no real volume."

	self record: 'read' intent: #freeSpace with: {aFileOrLocation printString}.
	^ freeBytes ifNil: [ 100 * 1024 * 1024 * 1024 ]
]

{ #category : 'processes' }
GtLFakeHost >> freezeTreesOf: theProcesses [
	^ self
		change: #terminateTree
		with: [ (theProcesses collect: [ :each | each pid printString ]) asArray ]
		do: [ super freezeTreesOf: theProcesses ]

]

{ #category : 'views' }
GtLFakeHost >> gtCallsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Calls';
		question: 'What did code ask of this host, in order, which calls changed something, and which native command would each be on its system?';
		priority: 5;
		items: [ calls withIndexCollect: [ :each :anIndex | anIndex -> each ] ];
		column: '#'
			text: [ :each | each key ]
			width: 40;
		column: 'Kind'
			text: [ :each | 
				| aKind |
				aKind := each value at: 'kind'.
				aKind = 'change' ifTrue: [ aKind asRopedText bold ] ifFalse: [ aKind ] ]
			width: 70;
		column: 'Intent'
			text: [ :each | each value at: 'intent' ]
			width: 140;
		column: 'Native command'
			text: [ :each | (each value at: 'native') ifNil: [ '' ] ];
		send: [ :each | each value ]
]

{ #category : 'views' }
GtLFakeHost >> gtFilesFor: aView [
	<gtView>
	^ aView columnedTree
		title: 'Files';
		question: 'Which files and folders are in the memory file system of this host, under which root, and how big is each file?';
		priority: 10;
		items: [ self filesIn: fileSystem root ];
		children: [ :each | each isDirectory ifTrue: [ self filesIn: each ] ifFalse: [ #() ] ];
		column: 'Name' text: [ :each | each basename ];
		column: 'Size'
			text: [ :each | each isFile ifTrue: [ each size printString ] ifFalse: [ '' ] ]
			width: 70;
		expandUpTo: 3
]

{ #category : 'views' }
GtLFakeHost >> gtProcessesFor: aView [
	<gtView>
	(self processes respondsTo: #gtProcessesFor:) ifFalse: [ ^ aView empty ].
	^ aView forward
		title: 'Processes';
		priority: 15;
		object: [ self processes ];
		view: #gtProcessesFor:
]

{ #category : 'testing' }
GtLFakeHost >> hasProgram: aPath [
	"Every program of my system is installed, but the ones an example takes away (withoutProgram:)."

	^ (self missingPrograms includes: aPath) not
]

{ #category : 'testing' }
GtLFakeHost >> isAlive: aProcess [
	"A fake process of GtLFakeProcesses answers itself; any other process is asked by its identity, of whatever processes service I hold."

	self record: 'read' intent: #isAlive with: {aProcess pid printString}.
	^ self processes
		isAlive: ((aProcess isKindOf: GtLFakeHostProcess)
				ifTrue: [ aProcess ]
				ifFalse: [ aProcess asProcessIdentity ])
]

{ #category : 'testing' }
GtLFakeHost >> isCaseSensitive [
	^ systemHost isCaseSensitive
]

{ #category : 'processes' }
GtLFakeHost >> kill: aProcess [
	^ self
		change: #terminateTree
		with: [ {aProcess pid printString} ]
		do: [ (aProcess asProcessIdentity isSameProcessAs: (self processes identityOf: aProcess pid))
				ifTrue: [ self processes basicSignal: 'KILL' pid: aProcess pid ] ]
]

{ #category : 'scripting' }
GtLFakeHost >> missingPrograms [
	^ missingPrograms ifNil: [ missingPrograms := Set new ]
]

{ #category : 'commands' }
GtLFakeHost >> nativeCommandFor: anIntent with: theArguments [
	"The command line my system's services render for anIntent, or the intent and its arguments where they have no command."

	| aCommand |
	aCommand := [ (anIntent = #unpackArchive and: [ theArguments size = 2 ])
			ifTrue: [ self files
					unpackCommandOf: (self fileAt: theArguments first)
					into: (self fileAt: theArguments second) ]
			ifFalse: [ (anIntent = #terminateTree and: [ theArguments size = 1 ])
					ifTrue: [ GtLCommand
							executable: '/bin/kill'
							arguments: {'-TERM'.
									theArguments first} ]
					ifFalse: [ nil ] ] ] on: GtLHostRefusal do: [ :aRefusal | nil ].
	^ aCommand
		ifNil: [ anIntent , ' '
				, (' ' join: (theArguments collect: [ :each | each isString ifTrue: [ each ] ifFalse: [ each printString ] ])) ]
		ifNotNil: [ aCommand commandString ]
]

{ #category : 'services' }
GtLFakeHost >> newAccount [
	^ systemHost newAccount
]

{ #category : 'services' }
GtLFakeHost >> newFiles [
	^ systemHost newFiles
]

{ #category : 'services' }
GtLFakeHost >> newLayout [
	^ systemHost newLayout
]

{ #category : 'services' }
GtLFakeHost >> newProcesses [
	^ fakeProcesses
]

{ #category : 'services' }
GtLFakeHost >> newShell [
	^ systemHost newShell
]

{ #category : 'services' }
GtLFakeHost >> newTerminals [
	^ systemHost newTerminals
]

{ #category : 'scripting' }
GtLFakeHost >> occupiedPorts [
	^ occupiedPorts ifNil: [ occupiedPorts := Set new ]
]

{ #category : 'processes' }
GtLFakeHost >> outputFileOf: theArguments [
	"The file a download command writes: the argument after curl's -o or wget's -O."

	^ fileSystem
		referenceTo: (theArguments
				at: ((theArguments indexOf: '-o') max: (theArguments indexOf: '-O')) + 1)
]

{ #category : 'processes' }
GtLFakeHost >> playClone: theArguments [
	"cp -R: the arguments after -R are the sources and the target; into an existing folder each source goes under its own name (cloneCommandOfEntries:into:), else the one source becomes the target (cloneCommandOf:to:)."

	| theSources aTarget |
	theSources := (theArguments allButFirst: (theArguments indexOf: '-R'))
			allButLast collect: [ :each | fileSystem referenceTo: each ].
	aTarget := fileSystem referenceTo: theArguments last.
	aTarget isDirectory
		ifTrue: [ theSources do: [ :each | each copyAllTo: aTarget / each basename ] ]
		ifFalse: [ theSources size = 1
				ifFalse: [ ^ self error: 'cp -R to ' , aTarget fullName , ', which is no folder, takes one source' ].
			theSources first copyAllTo: aTarget ]
]

{ #category : 'processes' }
GtLFakeHost >> playLong: aCommand exitCodeFile: anExitFile [
	"A long command of my files service played on my memory files, as my system would run it: an unpack of a fake archive (unpack:into:, the archive is the first argument that names a file, the folder the last), a clone (playClone:) or a download of a served URL (curl -o, wget -O: outputFileOf:). Writes the exit code: 0, or 1 when it failed; another command writes none."

	| theArguments anExitCode |
	theArguments := aCommand arguments.
	anExitCode := [ aCommand executable
			= (self files cloneCommandOf: fileSystem root to: fileSystem root) executable
			ifTrue: [ self playClone: theArguments.
				0 ]
			ifFalse: [ aCommand executable
					= (self files downloadCommandOf: '' to: fileSystem root) executable
					ifTrue: [ self download: theArguments last to: (self outputFileOf: theArguments).
						0 ]
					ifFalse: [ aCommand executable
							= (self files unpackCommandOf: fileSystem root into: fileSystem root) executable
							ifTrue: [ self
									unpack: (fileSystem
											referenceTo: (theArguments detect: [ :each | (fileSystem referenceTo: each) isFile ]))
									into: (fileSystem referenceTo: theArguments last).
								0 ]
							ifFalse: [ nil ] ] ] ] on: Error do: [ :anError | anError return: 1 ].
	anExitCode ifNil: [ ^ self ].
	anExitFile
		ensureDelete;
		writeStreamDo: [ :aStream | aStream print: anExitCode ]
]

{ #category : 'copying' }
GtLFakeHost >> postCopy [
	"The copy gets its own processes service on my state, so my service keeps me as its host."

	super postCopy.
	fakeProcesses := fakeProcesses copy
]

{ #category : 'processes' }
GtLFakeHost >> processOf: anIdentity name: aString [
	"The process my processes service has for anIdentity, or one of the identity when it ended already (a long command that ended at once)."

	^ (self processWithPid: anIdentity pid)
		ifNil: [ GtLHostProcess identity: anIdentity name: aString host: self ]
		ifNotNil: [ :aProcess |
			aProcess startTime = anIdentity startTime
				ifTrue: [ aProcess ]
				ifFalse: [ GtLHostProcess identity: anIdentity name: aString host: self ] ]
]

{ #category : 'processes' }
GtLFakeHost >> processWithPid: anInteger startTime: aString [
	self record: 'read' intent: #processIdentity with: {anInteger printString}.
	^ (self processWithPid: anInteger)
		ifNotNil: [ :aProcess | aProcess startTime = aString ifTrue: [ aProcess ] ifFalse: [ nil ] ]
]

{ #category : 'locations' }
GtLFakeHost >> readJson: aLocation [
	self record: 'read' intent: #readJson with: {aLocation printString}.
	^ super readJson: aLocation
]

{ #category : 'recording' }
GtLFakeHost >> record: aKind intent: anIntent with: theArguments [
	| aCall |
	aCall := OrderedDictionary new
			at: 'kind' put: aKind;
			at: 'intent' put: anIntent asString;
			at: 'native' put: (self nativeCommandFor: anIntent with: theArguments);
			yourself.
	calls add: aCall.
	^ aCall
]

{ #category : 'locations' }
GtLFakeHost >> rename: aLocation to: anotherLocation [
	^ self
		change: #rename
		with: {aLocation printString.
				anotherLocation printString}
		do: [ | aFile |
			aFile := self fileAt: aLocation.
			aFile fileSystem rename: aFile to: (self fileAt: anotherLocation) ]
]

{ #category : 'scripting' }
GtLFakeHost >> reusePid: anInteger name: aName [
	"The OS gave the pid of an ended process to another one (after a restart, say)."

	^ self processes reusePid: anInteger name: aName
]

{ #category : 'processes' }
GtLFakeHost >> run: aCommand [
	^ self
		change: #runCommand
		with: {aCommand printString}
		do: [ self processes basicRun: aCommand ]
]

{ #category : 'scripting' }
GtLFakeHost >> serve: aString at: aUrl [
	servedUrls at: aUrl put: aString
]

{ #category : 'initialization' }
GtLFakeHost >> setSystemHost: aHost processes: aProcessService [
	| aRoot |
	systemHost := aHost.
	readOnly := false.
	calls := OrderedCollection new.
	servedUrls := Dictionary new.
	fakeProcesses := aProcessService.
	fileSystem := FileSystem memory.
	aRoot := fileSystem root.
	#('downloads' 'images' 'journals' 'sessions' 'logs')
		do: [ :each | self root: each is: (aRoot / each) ensureCreateDirectory ]
]

{ #category : 'locations' }
GtLFakeHost >> sha256Of: aLocation [
	| aFile |
	self record: 'read' intent: #sha256 with: {aLocation printString}.
	aFile := self fileAt: aLocation.
	aFile exists ifFalse: [ ^ nil ].
	^ (SHA256 hashMessage: aFile contents asByteArray) hex
]

{ #category : 'processes' }
GtLFakeHost >> signal: aName treeOf: aProcess [
	"Fire and forget: the signal is sent now and nothing waits for the tree to end."

	^ self
		change: #terminateTree
		with: [ {aProcess pid printString} ]
		do: [ self processes basicSignal: aName treeOf: aProcess asProcessIdentity ]
]

{ #category : 'processes' }
GtLFakeHost >> spawn: aNameOrCommand [
	"A command goes to the processes service I hold (GtLFakeProcesses or an example's, such as the workbench's fake processes service); a name is a fake process of GtLFakeProcesses."

	| aName |
	^ self
		change: #spawnDetached
		with: [ aName := aNameOrCommand isString
					ifTrue: [ aNameOrCommand ]
					ifFalse: [ aNameOrCommand commandString ].
			{aName} ]
		do: [ aNameOrCommand isString
				ifTrue: [ self processes spawnNamed: aName ]
				ifFalse: [ self
						processOf: (self processes basicSpawnDetached: aNameOrCommand)
						name: aName ] ]
]

{ #category : 'processes' }
GtLFakeHost >> startLong: aCommand exitCodeFile: aLocation [
	"A process of the processes service I hold: GtLFakeProcesses leaves the exit code to the example, the workbench's fake processes service writes it as its long behaviour says. The file's folder is made first."

	^ self
		change: #spawnDetached
		with: [ {aCommand commandString.
				aLocation printString} ]
		do: [ (self fileAt: aLocation) parent ensureCreateDirectory.
			self
				processOf: (self processes basicStartLong: aCommand exitCodeFile: (self fileAt: aLocation))
				name: aCommand commandString ]
]

{ #category : 'scripting' }
GtLFakeHost >> stopServing: aUrl [
	"aUrl is no longer served: a download of it fails, as when the network is down."

	servedUrls removeKey: aUrl ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLFakeHost >> systemHost [
	"The host whose system I fake."

	^ systemHost
]

{ #category : 'accessing' }
GtLFakeHost >> systemName [
	^ systemHost systemName
]

{ #category : 'locations' }
GtLFakeHost >> unpack: anArchiveLocation into: aFolderLocation [
	"The fake archive is a JSON object of file names and contents."

	^ self
		change: #unpackArchive
		with: {anArchiveLocation.
				aFolderLocation}
		do: [ | theFiles aFolder aCount |
			theFiles := (STONJSON fromString: (self fileAt: anArchiveLocation) contents)
					at: 'files'.
			aFolder := (self fileAt: aFolderLocation) ensureCreateDirectory.
			aCount := 0.
			theFiles keys asSortedCollection
				do: [ :each | 
					(failUnpackAfter notNil and: [ aCount >= failUnpackAfter ])
						ifTrue: [ self error: 'the archive is damaged after ' , aCount printString , ' files' ].
					(aFolder / each) writeStreamDo: [ :s | s nextPutAll: (theFiles at: each) ].
					aCount := aCount + 1.
					unpackGate ifNotNil: [ :aGate | aGate wait ] ] ]
]

{ #category : 'scripting' }
GtLFakeHost >> unpackGate: aSemaphore [
	"The unpack waits on aSemaphore after its first file, so an example can terminate or cancel it half-way."

	unpackGate := aSemaphore
]

{ #category : 'scripting' }
GtLFakeHost >> withoutProgram: aPath [
	"My system has no program at aPath, as a distribution that does not install it."

	self missingPrograms add: aPath
]

{ #category : 'locations' }
GtLFakeHost >> write: aString to: aLocation [
	^ self
		change: #replaceFile
		with: {aLocation printString}
		do: [ | aFile |
			aFile := self fileAt: aLocation.
			aFile parent ensureCreateDirectory.
			(GtLAtomicFile on: aFile) write: aString.
			aFile ]
]

{ #category : 'locations' }
GtLFakeHost >> writeJson: aDictionary to: aLocation [
	"Atomic, and the text the real host writes (GtLAtomicFile class>>#jsonStringOf:): a temporary file renamed over the target. The memory file system cannot rename over a file, so the delete and the rename run as an unwind block, which a terminate completes: a process terminated in a write never leaves the file missing. A write cut before its temporary file is complete (a terminate, an error) deletes that file and leaves the target as it was."

	^ self
		change: #replaceFile
		with: {aLocation printString}
		do: [ | aFile aTemporary isWritten |
			aFile := self fileAt: aLocation.
			aFile parent ensureCreateDirectory.
			aTemporary := aFile parent / (aFile basename , '.tmp').
			isWritten := false.
			[ aTemporary
				ensureDelete;
				writeStreamDo: [ :s | s nextPutAll: (GtLAtomicFile jsonStringOf: aDictionary) ].
			isWritten := true ]
				ensure: [ isWritten
						ifTrue: [ aFile ensureDelete.
							aTemporary renameTo: aFile basename ]
						ifFalse: [ aTemporary ensureDelete ] ] ]
]
