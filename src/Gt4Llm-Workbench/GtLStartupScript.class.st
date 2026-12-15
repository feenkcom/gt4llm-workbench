"
I write startup.st, the script through which a session image gets the workbench code it runs and starts its startup steps. Its code-sync block (codeSyncSource) asks the spec's code sync whether the image loads the manager's workbench packages or keeps its own, and answers the bootstrap packages to load: all of them, or, when the image keeps its workbench code, only the client packages it lacks; kept code without a workbench package fails the start. The script then runs the startup steps from the descriptor, and any error, a refusal of the code sync too, writes a failed status itself, with the pid of the platform (GtLPlatform>>currentProcessIdSource).
"
Class {
	#name : 'GtLStartupScript',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'export'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'instance creation' }
GtLStartupScript class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'accessing' }
GtLStartupScript >> codeSyncSource [
	"The source of the block the startup script evaluates with the image's GtLStartupRun class (or nil) and a test of whether the image has a package: it answers the names of the bootstrap packages to load. It is plain code that an image without the workbench runs; the fake process runner evaluates it from the written script."

	| theNames theWorkbenchNames theCodeSync |
	theNames := export packageNames asArray.
	theWorkbenchNames := theNames
			select: [ :each | self workbenchPackageNames includes: each ].
	theCodeSync := workSession spec codeSync.
	^ '[ :theImagesRunClass :hasPackage | | aDecision |
	aDecision := ' , (theCodeSync loadDecisionSourceWithDigest: export digest)
		, ' value: theImagesRunClass.
	aDecision = #refuse ifTrue: [ Error signal: '
		, theCodeSync refusalText printString
		, ' ].
	aDecision = #load
		ifTrue: [ ' , theNames printString
		, ' ]
		ifFalse: [
			(' , theWorkbenchNames printString
		, ' reject: hasPackage)
				ifNotEmpty: [ :theMissing | Error signal: '
		, ('the image keeps its own workbench code (' , theCodeSync summaryText
				, ') but has no package ') printString
		, ' , ('', '' join: theMissing) ].
			'
		, (theNames reject: [ :each | theWorkbenchNames includes: each ]) asArray
				printString , ' reject: hasPackage ] ]'
]

{ #category : 'accessing' }
GtLStartupScript >> contents [
	workSession spec codeSync isResolved
		ifFalse: [ ^ self
				error: 'the code sync is not known: ' , workSession spec codeSync problem ].
	^ self template
		format: (Dictionary new
				at: 'session' put: workSession name;
				at: 'codeDirectory' put: export directory fullName;
				at: 'digest' put: export digest;
				at: 'codeSync' put: self codeSyncSource;
				at: 'sessionPackage' put: GtLStartupRun package name asString;
				at: 'protocolVersion' put: GtLImageStatus protocolVersion printString;
				at: 'currentProcessId'
					put: workSession environment platform currentProcessIdSource;
				at: 'heartbeatSeconds'
					put: workSession workbench settings heartbeatPeriod asSeconds printString;
				at: 'descriptor'
					put: (workSession fileNamed: GtLWorkSessionDescriptor fileName) fullName;
				at: 'statusFile'
					put: (workSession fileNamed: GtLImageStatus fileName) fullName;
				yourself)
]

{ #category : 'accessing' }
GtLStartupScript >> export [
	^ export
]

{ #category : 'accessing' }
GtLStartupScript >> file [
	^ workSession fileNamed: 'startup.st'
]

{ #category : 'gt-extensions' }
GtLStartupScript >> gtContentsFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Script';
		priority: 10;
		question: 'What exactly does the session image run at start?';
		text: [ export digest
				ifNil: [ 'not exported yet: send #write' ]
				ifNotNil: [ self contents ] ]
]

{ #category : 'initialization' }
GtLStartupScript >> setWorkSession: aWorkSession [
	workSession := aWorkSession.
	export := GtLBootstrapExport
			packageNames: aWorkSession spec bootstrapPackages
			exportsDirectory: aWorkSession workbench layout exportsDirectory
			exporter: aWorkSession environment packageExporter
]

{ #category : 'accessing' }
GtLStartupScript >> template [
	"The script asks the code sync which bootstrap packages to load (codeSyncSource) and loads them with one loader (a class that moved between them is never left half-moved); the digest is set when the workbench code was loaded. Then it runs the startup steps of the descriptor. A failure, a refusal of the code sync too, is written as a failed status so the manager does not wait for the timeout."

	^ '"Written by the workbench for the work session {session}. The image runs it at every start."
[ | codeDirectory thePackagesToLoad |
codeDirectory := ''{codeDirectory}'' asFileReference.
thePackagesToLoad := {codeSync}
	value: (Smalltalk at: #GtLStartupRun ifAbsent: [ nil ])
	value: [ :aName | (aName asPackageIfAbsent: [ nil ]) notNil ].
thePackagesToLoad ifNotEmpty: [
	| aLoader |
	aLoader := MCMultiPackageLoader new.
	thePackagesToLoad do: [ :aName |
		aLoader updatePackage: (MCPackage named: aName) withSnapshot: (TonelReader on: codeDirectory fileName: aName) snapshot ].
	[ aLoader load ] on: Warning do: [ :aWarning | aWarning resume ] ].
(thePackagesToLoad includes: ''{sessionPackage}'')
	ifTrue: [ (Smalltalk at: #GtLStartupRun) loadedCodeDigest: ''{digest}'' ].
(Smalltalk at: #GtLStartupRun) runFromDescriptorFile: ''{descriptor}'' asFileReference heartbeatPeriod: {heartbeatSeconds} seconds ]
	on: Error
	do: [ :anError |
		''{statusFile}'' asFileReference
			ensureDelete;
			writeStreamDo: [ :aStream |
				aStream nextPutAll: (NeoJSONWriter toString: (Dictionary new
					at: ''state'' put: ''failed'';
					at: ''protocolVersion'' put: {protocolVersion};
					at: ''steps'' put: (Array with: (Dictionary new
						at: ''label'' put: ''Load the workbench code'';
						at: ''state'' put: ''failed'';
						at: ''fatal'' put: true;
						at: ''message'' put: anError messageText asString;
						yourself));
					at: ''identity'' put: (Dictionary new
						at: ''pid'' put: {currentProcessId};
						at: ''vmSessionId'' put: Smalltalk session id asString;
						yourself);
					yourself)) ] ]
'
]

{ #category : 'accessing' }
GtLStartupScript >> workbenchPackageNames [
	"The workbench's own packages: they follow the code sync; the other bootstrap packages (of client steps and writers) are loaded where the image lacks them."

	^ {GtLStartupRun package name asString.
		GtLWorkbench package name asString}
]

{ #category : 'writing' }
GtLStartupScript >> write [
	export ensureExported.
	(GtLAtomicFile on: self file) write: self contents withUnixLineEndings.
	^ self file
]
