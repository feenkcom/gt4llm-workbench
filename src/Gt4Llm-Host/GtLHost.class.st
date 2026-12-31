"
I am the operating system the image runs on, seen as a set of services: the workbench's OS layer.

Code that starts processes, runs commands or changes files asks me for an intent (start a detached process, unpack an archive, replace a file) and never builds a native command itself, so the same code runs on every system, a plan can show a step before it runs, and an example puts a fake system in my place. My services render the intents for my system: {{gtMethod:GtLHost>>#processes}}, {{gtMethod:GtLHost>>#files}}, {{gtMethod:GtLHost>>#shell}}, {{gtMethod:GtLHost>>#layout}}, {{gtMethod:GtLHost>>#account}} and {{gtMethod:GtLHost>>#ports}}; simple file changes I make myself ({{gtMethod:GtLHost>>#write:to:}}, {{gtMethod:GtLHost>>#rename:to:}}, {{gtMethod:GtLHost>>#deleteTree:}}). Every program a command runs is found by my one rule, {{gtMethod:GtLHost>>#programNamed:usually:}} ({{gtClass:GtLProgramSearch}}).

The rules a caller relies on:
- every change goes through one gate, {{gtMethod:GtLHost>>#change:do:}}; my read-only copy ({{gtMethod:GtLHost>>#asReadOnly}}) refuses it with {{gtClass:GtLReadOnlyHostRefusal}}. {{gtClass:GtLAtomicFile}} and {{gtClass:GtLLockFile}} work below the gate, so code that uses them directly is not refused;
- an intent my system has not built is refused by one rule ({{gtMethod:GtLHost>>#refusalFor:}}, {{gtClass:GtLHostRefusal}}) that names the intent, my system and the missing capability; a client adds intents and capabilities in class-side methods marked `<gtlHostIntents>` and `<gtlHostCapabilities>`;
- {{gtMethod:GtLHost>>#canonicalKeyOf:}} gives two spellings of one folder one key, also before the folder exists.

{{gtMethod:GtLHost class>>#current}} is the host of this VM, detected once per image start, unless a client set another ({{gtMethod:GtLHost class>>#current:}}). Each system is a subclass under {{gtClass:GtLPosixHost}} or {{gtClass:GtLUnbuiltHost}}; a system I do not know is a {{gtClass:GtLUnknownHost}}, never POSIX ({{gtMethod:GtLHost class>>#forOSPlatform:}}).
"
Class {
	#name : 'GtLHost',
	#superclass : 'Object',
	#instVars : [
		'architecture',
		'readOnly',
		'services',
		'programSearch'
	],
	#classVars : [
		'Current',
		'Detected',
		'DetectedSession'
	],
	#category : 'Gt4Llm-Host-Host',
	#package : 'Gt4Llm-Host',
	#tag : 'Host'
}

{ #category : 'instance creation' }
GtLHost class >> architecture: anArchitecture [
	"A host that says it runs on anArchitecture whatever the VM runs on: examples pin it, so that they name the same downloads on every machine."

	^ self new architecture: anArchitecture
]

{ #category : 'capabilities' }
GtLHost class >> capabilityLabels [
	"The capabilities a system may have built, with their labels: the generic ones, and those a client declares in a class-side method of mine with the pragma <gtlHostCapabilities> that answers a dictionary like genericCapabilityLabels."

	| theLabels |
	theLabels := self genericCapabilityLabels.
	(Pragma allNamed: #gtlHostCapabilities in: GtLHost class)
		do: [ :each | theLabels addAll: (GtLHost perform: each method selector) ].
	^ theLabels
]

{ #category : 'accessing' }
GtLHost class >> current [
	"The host of this VM: the one a client set (current:), else the one that runs on OSPlatform current, detected once per image start."

	Current ifNotNil: [ ^ Current ].
	(Detected notNil and: [ DetectedSession == Smalltalk session ])
		ifFalse: [ Detected := self forOSPlatform: OSPlatform current.
			DetectedSession := Smalltalk session ].
	^ Detected
]

{ #category : 'accessing' }
GtLHost class >> current: aHostOrNil [
	"A client's host for this image: the workbench image's environment and the startup of an agent image take it; nil goes back to the host of the VM."

	Current := aHostOrNil
]

{ #category : 'accessing' }
GtLHost class >> forOSPlatform: anOSPlatform [
	^ (self
		hostClassAmong: self allSubclasses
		such: [ :each | each runsOn: anOSPlatform ]
		ifNone: [ ^ GtLUnknownHost named: anOSPlatform name asString ]) new
]

{ #category : 'capabilities' }
GtLHost class >> genericCapabilityLabels [
	^ Dictionary new
		at: #imageProcesses put: 'process identity, detaching and tree termination';
		at: #atomicFiles put: 'replacing a file atomically';
		at: #releaseImages put: 'the release layout and the installer asset';
		at: #copyWithLinks put: 'junctions or hard links';
		at: #ports put: 'reliable port checks';
		at: #commands put: 'a shell and its commands';
		yourself
]

{ #category : 'capabilities' }
GtLHost class >> genericIntents [
	"The intents of the generic actions and services, with their labels and the capabilities they need (intents)."

	^ Dictionary new
		at: #startImage put: 'Starting an image' -> #imageProcesses;
		at: #stopImage put: 'Stopping an image' -> #imageProcesses;
		at: #killImage put: 'Killing an image' -> #imageProcesses;
		at: #spawnDetached put: 'Starting a detached process' -> #imageProcesses;
		at: #identifyProcess
			put: 'Telling a process by its pid and start time' -> #imageProcesses;
		at: #terminateTree put: 'Stopping a process tree' -> #imageProcesses;
		at: #replaceFile put: 'Replacing a file' -> #atomicFiles;
		at: #downloadFile put: 'Downloading a file' -> #commands;
		at: #downloadRelease put: 'Downloading a GT release' -> #releaseImages;
		at: #unpackArchive put: 'Unpacking an archive' -> #commands;
		at: #cloneTree put: 'Copying a folder tree' -> #commands;
		at: #linkFile put: 'Linking a file' -> #copyWithLinks;
		at: #probePorts put: 'Checking ports' -> #ports;
		at: #runCommand put: 'Running a command' -> #commands;
		at: #writeScripts put: 'Writing scripts and hook commands' -> #commands;
		yourself
]

{ #category : 'instance creation' }
GtLHost class >> hostClassAmong: theClasses such: aBlock ifNone: anAbsentBlock [
	"The concrete host class for which aBlock holds that is the closest to me, then the first by name: the workbench's own host of a system, never a client's subclass of it (a client sets its host with current: or the environment's host:)."

	| theCandidates |
	theCandidates := theClasses select: [ :each | each isAbstract not and: [ aBlock value: each ] ].
	theCandidates ifEmpty: [ ^ anAbsentBlock value ].
	^ (theCandidates
		asSortedCollection: [ :a :b | 
			a allSuperclasses size < b allSuperclasses size
				or: [ a allSuperclasses size = b allSuperclasses size and: [ a name <= b name ] ] ]) first
]

{ #category : 'capabilities' }
GtLHost class >> intents [
	"Every intent a planner or a service may ask, with its label and the capability it needs: the generic ones, and those a client declares in a class-side method of mine with the pragma <gtlHostIntents> that answers a dictionary like genericIntents."

	| theIntents |
	theIntents := self genericIntents.
	(Pragma allNamed: #gtlHostIntents in: GtLHost class)
		do: [ :each | theIntents addAll: (GtLHost perform: each method selector) ].
	^ theIntents
]

{ #category : 'testing' }
GtLHost class >> isAbstract [
	^ self == GtLHost or: [ self == GtLPosixHost or: [ self == GtLUnbuiltHost ] ]
]

{ #category : 'instance creation' }
GtLHost class >> linux [
	^ GtLLinuxHost new
]

{ #category : 'accessing' }
GtLHost class >> loopbackUrlOfPort: aPort [
	"The URL of an HTTP server of this machine on aPort, by the address the servers listen on (127.0.0.1, GtLGuardedHttpServer), never localhost, which a client may resolve to ::1 first."

	^ 'http://127.0.0.1:' , aPort printString , '/'
]

{ #category : 'instance creation' }
GtLHost class >> macOS [
	^ GtLMacHost new
]

{ #category : 'instance creation' }
GtLHost class >> named: aSystemName architecture: anArchitecture [
	"The host of the system that calls itself aSystemName (MacOS, Linux, Windows) with anArchitecture, whatever the VM runs on; an unknown name gets a host without capabilities."

	^ (self
		hostClassAmong: self allSubclasses
		such: [ :each | each systemName = aSystemName ]
		ifNone: [ ^ (GtLUnknownHost named: aSystemName) architecture: anArchitecture ])
		architecture: anArchitecture
]

{ #category : 'testing' }
GtLHost class >> runsOn: anOSPlatform [
	^ false
]

{ #category : 'accessing' }
GtLHost class >> systemName [
	"The name of the system my instances are, for the systems I know; nil for the others."

	^ nil
]

{ #category : 'instance creation' }
GtLHost class >> windows [
	^ GtLWindowsHost new
]

{ #category : 'services' }
GtLHost >> account [
	^ self service: #account ifAbsent: [ self newAccount ]
]

{ #category : 'accessing' }
GtLHost >> architecture [
	"aarch64 or x86_64, as the VM names the processor, unless pinned (architecture:)."

	^ architecture
		ifNil: [ (#('aarch64' 'arm64') includes: (Smalltalk vm getSystemAttribute: 1003))
				ifTrue: [ 'aarch64' ]
				ifFalse: [ 'x86_64' ] ]
]

{ #category : 'accessing' }
GtLHost >> architecture: aString [
	architecture := aString
]

{ #category : 'read only' }
GtLHost >> asReadOnly [
	"A copy with services of its own (they hold it as their host) that reads as I read and refuses every change with GtLReadOnlyHostRefusal. It shares my program search, made before the copy."

	self programSearch.
	^ self copy beReadOnly
]

{ #category : 'read only' }
GtLHost >> beReadOnly [
	readOnly := true
]

{ #category : 'locations' }
GtLHost >> bytesIn: aLocation [
	"The bytes of the files of a file or of a folder tree, through my files service (GtLFileService>>#bytesIn:); a link counts nothing and is never followed, a missing file counts nothing."

	^ self files bytesIn: (self fileAt: aLocation)
]

{ #category : 'resources' }
GtLHost >> canonicalKeyOf: aFileOrLocation [
	"A resource key that two spellings of one folder share: the real path, case-folded where the file system is not case sensitive (gt-1 and GT-1 on macOS are one key; /tmp and /private/tmp too). A folder that does not exist yet has the key it will have: the real path of its longest existing parent, then the rest of its path; a link whose target does not exist yet is followed to that target (up to 32 links)."

	| anExisting theRest aName theLinksLeft |
	anExisting := (self fileAt: aFileOrLocation) asAbsolute.
	theRest := OrderedCollection new.
	theLinksLeft := 32.
	[ anExisting exists or: [ anExisting isRoot ] ]
		whileFalse: [ (anExisting isSymlink and: [ theLinksLeft > 0 ])
				ifTrue: [ theLinksLeft := theLinksLeft - 1.
					anExisting := (self files linkTargetOf: anExisting) asAbsolute ]
				ifFalse: [ theRest addFirst: anExisting basename.
					anExisting := anExisting parent ] ].
	aName := (theRest
			inject: (self files realPathOf: anExisting)
			into: [ :aParent :each | aParent / each ]) fullName.
	^ self isCaseSensitive ifTrue: [ aName ] ifFalse: [ aName asLowercase ]
]

{ #category : 'capabilities' }
GtLHost >> capabilities [
	"What my system has built: the capabilities of GtLHost class>>capabilityLabels."

	^ self subclassResponsibility
]

{ #category : 'changing' }
GtLHost >> change: anIntent do: aBlock [
	"The one gate of every change: refused on a read-only copy and when my system cannot do anIntent."

	self isReadOnly
		ifTrue: [ ^ GtLReadOnlyHostRefusal signal: anIntent , ' asked of a read-only host' ].
	self refuseUnless: anIntent.
	^ aBlock value
]

{ #category : 'locations' }
GtLHost >> childNamesOf: aLocation [
	| aFile |
	aFile := self fileAt: aLocation.
	^ aFile exists
		ifTrue: [ (aFile children collect: [ :each | each basename ]) asSortedCollection asArray ]
		ifFalse: [ #() ]
]

{ #category : 'locations' }
GtLHost >> contentsOf: aLocation [
	"The text of a file, or nil when it is missing."

	| aFile |
	aFile := self fileAt: aLocation.
	aFile exists ifFalse: [ ^ nil ].
	^ aFile contents
]

{ #category : 'locations' }
GtLHost >> copyFile: aLocation to: anotherLocation [
	"Copies one file to a path where nothing is yet; the folder is made first."

	^ self
		change: #copyFile
		do: [ | aFile |
			aFile := self fileAt: anotherLocation.
			aFile parent ensureCreateDirectory.
			(self fileAt: aLocation) copyTo: aFile.
			aFile ]
]

{ #category : 'locations' }
GtLHost >> deleteTree: aLocation [
	"Deletes a file, or a folder with everything in it, never following a link: a link is removed as a link (GtLSafeDeletion). Answers the deletion, which counts what it removed."

	^ self
		change: #deleteTree
		do: [ GtLSafeDeletion new
				deleteTree: (self fileAt: aLocation);
				yourself ]
]

{ #category : 'locations' }
GtLHost >> ensureFolder: aLocation [
	^ self change: #ensureFolder do: [ (self fileAt: aLocation) ensureCreateDirectory ]
]

{ #category : 'locations' }
GtLHost >> exists: aLocation [
	^ (self fileAt: aLocation) exists
]

{ #category : 'locations' }
GtLHost >> fileAt: aFileOrLocation [
	"A file reference as it is. I resolve no location (a root and a path): its operation environment does (GtLOperationEnvironment>>#fileAt:)."

	(aFileOrLocation respondsTo: #root) ifFalse: [ ^ aFileOrLocation ].
	^ self
		error: 'no root named ' , aFileOrLocation root asString
				, ': a host resolves no location, its operation environment does'
]

{ #category : 'services' }
GtLHost >> files [
	^ self service: #files ifAbsent: [ self newFiles ]
]

{ #category : 'locations' }
GtLHost >> freeBytesAt: aFileOrLocation [
	"The free bytes of the volume of the folder, or of its nearest existing parent (GtLFileService>>#freeBytesAt:)."

	^ self files freeBytesAt: (self fileAt: aFileOrLocation)
]

{ #category : 'processes' }
GtLHost >> freezeTreesOf: theProcesses [
	"STOP for each of theProcesses and its tree, in rounds until a round finds no new member (GtLProcessService>>#frozenTreeOf:): a stopped process starts no child. Answers every live process of the trees as confirmed identities, theProcesses first."

	^ ((self processes
		frozenTreeOf: (theProcesses collect: [ :each | each asProcessIdentity ]))
		collect: [ :each | self processWithPid: each pid startTime: each startTime ])
		reject: [ :each | each isNil ]
]

{ #category : 'views' }
GtLHost >> gtCapabilitiesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Capabilities';
		question: 'Which capabilities has this system built, and what does each one let a caller do?';
		priority: 25;
		items: [ | theBuilt |
			theBuilt := self capabilities.
			(GtLHost capabilityLabels associations
				asSortedCollection: [ :a :b | a key < b key ])
				collect: [ :each | 
					{each key.
						each value.
						theBuilt includes: each key} ] ];
		column: 'Capability'
			text: [ :each | each first ]
			width: 140;
		column: 'Built'
			text: [ :each | 
				(each at: 3)
					ifTrue: [ 'yes' ]
					ifFalse: [ 'no' asRopedText foreground: Color red ] ]
			width: 50;
		column: 'What it is' text: [ :each | each second ]
]

{ #category : 'views' }
GtLHost >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Summary';
		question: 'Which system is this host, and may it change anything?';
		priority: 20;
		items: [ {'System' -> self systemName.
				'Architecture' -> self architecture.
				'Read only' -> (self isReadOnly ifTrue: [ 'yes' ] ifFalse: [ 'no' ])} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 140;
		column: 'Value'
			text: [ :each | each value isString ifTrue: [ each value ] ifFalse: [ each value printString ] ];
		send: [ :each | each value ]
]

{ #category : 'capabilities' }
GtLHost >> hasCapability: aSymbol [
	^ self capabilities includes: aSymbol
]

{ #category : 'testing' }
GtLHost >> hasProgram: aPath [
	"Whether my system has an executable file at the absolute aPath, so that a look-up takes it and a service picks its fallback where a distribution does not install it."

	| aFile |
	(self isAbsolutePath: aPath) ifFalse: [ ^ false ].
	aFile := FileSystem disk referenceTo: aPath.
	^ aFile isFile and: [ aFile isExecutable ]
]

{ #category : 'programs' }
GtLHost >> imagePath [
	"The PATH of this image's process, in whose folders a program is looked for first."

	^ Smalltalk os environment at: 'PATH' ifAbsent: [ nil ]
]

{ #category : 'initialization' }
GtLHost >> initialize [
	super initialize.
	programSearch := GtLProgramSearch new
]

{ #category : 'paths' }
GtLHost >> isAbsolutePath: aString [
	"Whether my system reads aString as a path from the root of a file system, so that it names the same file whatever folder a process starts in: a slash first, as macOS and Linux read it."

	^ aString beginsWith: '/'
]

{ #category : 'testing' }
GtLHost >> isAlive: aProcess [
	^ self processes isAlive: aProcess asProcessIdentity
]

{ #category : 'testing' }
GtLHost >> isCaseSensitive [
	^ self subclassResponsibility
]

{ #category : 'locations' }
GtLHost >> isFile: aLocation [
	"Whether a regular file is there (not a folder)."

	^ (self fileAt: aLocation) isFile
]

{ #category : 'locations' }
GtLHost >> isFolder: aLocation [
	"Whether a folder is there, not a link to one: isDirectory follows a link."

	| aFile |
	aFile := self fileAt: aLocation.
	^ aFile isSymlink not and: [ aFile isDirectory ]
]

{ #category : 'testing' }
GtLHost >> isReadOnly [
	^ readOnly = true
]

{ #category : 'processes' }
GtLHost >> kill: aProcess [
	^ self processes signal: 'KILL' identity: aProcess asProcessIdentity
]

{ #category : 'services' }
GtLHost >> layout [
	^ self service: #layout ifAbsent: [ self newLayout ]
]

{ #category : 'programs' }
GtLHost >> loginShellProgram [
	"The account's login shell, in whose PATH a program is looked for when this image's has none; nil on a system without one."

	^ nil
]

{ #category : 'paths' }
GtLHost >> nativePathOf: aFile [
	"The path as my system writes it into a script, a command or an agent file."

	^ self files nativePathOf: aFile
]

{ #category : 'services' }
GtLHost >> newAccount [
	^ self subclassResponsibility
]

{ #category : 'services' }
GtLHost >> newFiles [
	^ self subclassResponsibility
]

{ #category : 'services' }
GtLHost >> newLayout [
	^ self subclassResponsibility
]

{ #category : 'services' }
GtLHost >> newProcesses [
	^ self subclassResponsibility
]

{ #category : 'services' }
GtLHost >> newShell [
	^ self subclassResponsibility
]

{ #category : 'locations' }
GtLHost >> overwriteJson: aDictionary in: aLocation [
	"Not atomic: writes over the file in place, padded with spaces to the size it had, so a volume too full for a temporary file still takes it; a missing file is made. A text longer than the file grows it, which a full volume takes only within the file's last block. Only for a small record written where a stop half way is told by its readers (GtLFolderMarker>>#deleteFolder:on:)."

	^ self
		change: #replaceFile
		do: [ | aFile aString |
			aFile := self fileAt: aLocation.
			aString := GtLCanonicalJson textOf: aDictionary.
			aString := aString
					, (String
							new: ((aFile exists ifTrue: [ aFile size ] ifFalse: [ 0 ]) - aString utf8Encoded size
									max: 0)
							withAll: $ ).
			aFile
				binaryWriteStreamDo: [ :aStream | aStream nextPutAll: aString utf8Encoded ].
			aFile ]
]

{ #category : 'services' }
GtLHost >> ports [
	^ self service: #ports ifAbsent: [ GtLPortProbe new ]
]

{ #category : 'copying' }
GtLHost >> postCopy [
	super postCopy.
	services := nil
]

{ #category : 'printing' }
GtLHost >> printOn: aStream [
	aStream
		nextPutAll: self systemName;
		nextPutAll: ' host'.
	self isReadOnly ifTrue: [ aStream nextPutAll: ' (read only)' ]
]

{ #category : 'processes' }
GtLHost >> processGroupLeftBy: aProcess [
	"The live members of the process group aProcess leads, but aProcess, as confirmed identities (GtLProcessService>>#groupMembersOf:). Only for the step that started aProcess and saw it alive at its last look (GtLStepContext>>#stopTheGroupLeftBy:); a stored identity is refused, since a group of a gone process's id may be another program's."

	(aProcess isKindOf: GtLProcessIdentity)
		ifTrue: [ ^ self
				error: 'the process group of a stored identity is never listed: '
						, aProcess printString ].
	^ ((self processes groupMembersOf: aProcess asProcessIdentity)
		collect: [ :each | self processWithPid: each pid startTime: each startTime ])
		reject: [ :each | each isNil ]
]

{ #category : 'processes' }
GtLHost >> processTreeOf: aProcess [
	"The live processes of aProcess's tree, root first, from one listing: taken before any signal, since once the root is gone its children are no longer found below it. Each member is a confirmed identity (pid and start time)."

	^ ((self processes treeOf: aProcess asProcessIdentity)
		collect: [ :each | self processWithPid: each pid startTime: each startTime ])
		reject: [ :each | each isNil ]
]

{ #category : 'processes' }
GtLHost >> processWithPid: anInteger [
	"The process that has the pid now, with its start time: after a restart it may be another process than the one that had it."

	^ self processes hostProcessWithPid: anInteger on: self
]

{ #category : 'processes' }
GtLHost >> processWithPid: anInteger startTime: aString [
	"Only a confirmed identity: the pid and the start time the process had when it was owned."

	^ (self processWithPid: anInteger)
		ifNotNil: [ :aProcess | aProcess startTime = aString ifTrue: [ aProcess ] ifFalse: [ nil ] ]
]

{ #category : 'services' }
GtLHost >> processes [
	^ self service: #processes ifAbsent: [ self newProcesses ]
]

{ #category : 'programs' }
GtLHost >> programNamed: aName usually: aPathOrNil [
	"The one rule for finding a program the workbench and the agent images run by name (GtLProgramSearch>>#pathOf:usually:on:): aPathOrNil, its usual place, while it is an executable file; else an absolute path to an executable file named aName in a folder of this image's PATH, then of the login shell's; else aPathOrNil (nil where it has none)."

	^ self programSearch
		pathOf: aName
		usually: aPathOrNil
		on: self
]

{ #category : 'programs' }
GtLHost >> programSearch [
	"The program look-up and what it read, shared with my copies (asReadOnly): each reads through itself, so a read-only copy runs no shell."

	^ programSearch ifNil: [ programSearch := GtLProgramSearch new ]
]

{ #category : 'locations' }
GtLHost >> readJson: aLocation [
	| aFile |
	aFile := self fileAt: aLocation.
	aFile exists ifFalse: [ ^ nil ].
	^ GtLCanonicalJson readFile: aFile
]

{ #category : 'capabilities' }
GtLHost >> refusalFor: anIntent [
	"nil when I can do anIntent, else the one text of every refusal: <intent label> is not built for <system name> yet: it needs <capability label>. An intent that needs no capability is never refused."

	| anEntry |
	anEntry := self class intents at: anIntent ifAbsent: [ ^ nil ].
	(self hasCapability: anEntry value) ifTrue: [ ^ nil ].
	^ anEntry key , ' is not built for ' , self systemName , ' yet: it needs '
		, (self class capabilityLabels at: anEntry value)
]

{ #category : 'capabilities' }
GtLHost >> refuseUnless: anIntent [
	(self refusalFor: anIntent) ifNotNil: [ :aText | GtLHostRefusal signal: aText ]
]

{ #category : 'locations' }
GtLHost >> rename: aLocation to: anotherLocation [
	"Gives a file or a folder another path on the same volume, in one rename(2): signals FileExists when something is at that path already, and never moves into it or copies."

	^ self
		change: #rename
		do: [ | aFile |
			aFile := self fileAt: aLocation.
			aFile fileSystem rename: aFile to: (self fileAt: anotherLocation) ]
]

{ #category : 'locations' }
GtLHost >> resolve: aLocation in: aFolder [
	"The one resolution of a location (a root and a path) under the folder of its root: an empty path is the folder itself."

	^ aLocation path isEmpty
		ifTrue: [ aFolder ]
		ifFalse: [ aFolder resolveString: aLocation path ]
]

{ #category : 'processes' }
GtLHost >> run: aCommand [
	"A short command, answering its result (GtLCommandResult)."

	^ self processes runShort: aCommand
]

{ #category : 'services' }
GtLHost >> service: aName ifAbsent: aBlock [
	services ifNil: [ services := Dictionary new ].
	^ services
		at: aName
		ifAbsentPut: [ aBlock value
				host: self;
				yourself ]
]

{ #category : 'locations' }
GtLHost >> sha256Of: aLocation [
	| aFile |
	aFile := self fileAt: aLocation.
	aFile exists ifFalse: [ ^ nil ].
	^ self files sha256Of: aFile
]

{ #category : 'services' }
GtLHost >> shell [
	"The language of the scripts, environment files and hook commands written for agents (GtLShellDialect)."

	^ self service: #shell ifAbsent: [ self newShell ]
]

{ #category : 'processes' }
GtLHost >> signal: aSignalName treeOf: aProcess [
	"Fire and forget: the signal goes to the whole tree now, and nothing waits for it to end."

	^ self processes signal: aSignalName treeOf: aProcess asProcessIdentity
]

{ #category : 'processes' }
GtLHost >> spawn: aCommand [
	"A detached process (GtLHostProcess)."

	^ self processes
		hostProcessOf: (self processes spawnDetached: aCommand)
		name: aCommand commandString
		on: self
]

{ #category : 'processes' }
GtLHost >> startLong: aCommand exitCodeFile: aLocation [
	"A detached command (GtLHostProcess) that writes its exit code into the file at aLocation when it ends."

	^ self processes
		hostProcessOf: (self processes
				startLong: aCommand
				exitCodeFile: (self fileAt: aLocation))
		name: aCommand commandString
		on: self
]

{ #category : 'accessing' }
GtLHost >> systemName [
	^ self class systemName ifNil: [ self subclassResponsibility ]
]

{ #category : 'locations' }
GtLHost >> write: aString to: aLocation [
	"Atomic: GtLAtomicFile writes a temporary file and renames it over the target; the folder is made first."

	^ self
		change: #replaceFile
		do: [ | aFile |
			aFile := self fileAt: aLocation.
			aFile parent ensureCreateDirectory.
			(GtLAtomicFile on: aFile) write: aString.
			aFile ]
]

{ #category : 'locations' }
GtLHost >> writeJson: aDictionary to: aLocation [
	"Atomic and canonical (GtLCanonicalJson class>>#write:toFile:)."

	^ self
		change: #replaceFile
		do: [ | aFile |
			aFile := self fileAt: aLocation.
			aFile parent ensureCreateDirectory.
			GtLCanonicalJson write: aDictionary toFile: aFile ]
]
