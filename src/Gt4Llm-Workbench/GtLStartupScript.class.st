"
I am `startup.st` of a work session's folder, the script an agent image runs at every start: it loads the workbench code the image needs, then runs the image's startup steps.

{{gtMethod:GtLStartupScript>>#write}} makes sure the bootstrap export exists ({{gtClass:GtLBootstrapExport}}) and writes the script, which then, in the agent image:
- asks the spec's code policy whether the image loads the workbench image's workbench packages or keeps its own, and refuses with the policy's own text when the policy says so ({{gtMethod:GtLStartupScript>>#codePolicySource}}); the other bootstrap packages, of client steps and writers, are loaded only where the image lacks them;
- leaves out an optional agent-image package whose classes the image lacks, such as Gt4Llm-Operations-Beacon in an image without Beacon ({{gtMethod:GtLStartupScript>>#optionalPackagesSource}});
- loads the packages with one loader, so a class that moved between them keeps its instances, and empties a former workbench package the image still has;
- runs the startup steps of the descriptor ({{gtMethod:GtLStartupRun class>>#runFromDescriptorFile:heartbeatPeriod:}}); any error, a refusal too, writes a failed status ({{gtMethod:GtLStartupScript>>#failureHandlerTemplate}}).

The step that writes me is {{gtClass:GtLWriteStartupScriptAction}}; my Script view shows the script once it is written.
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
GtLStartupScript >> codePolicySource [
	"The source of the block the startup script evaluates with the image's GtLStartupRun class (or nil) and a test of whether the image has a package: it answers the names of the bootstrap packages to load, all of them, or, when the image keeps its workbench code, the client packages it lacks. A refusal fails with the text of the policy's refusalTextSource. It is plain code that an image without the workbench runs; the fake processes service evaluates it from the written script."

	| theNames theWorkbenchNames theCodePolicy |
	theNames := export packageNames asArray.
	theWorkbenchNames := theNames
			select: [ :each | self workbenchPackageNames includes: each ].
	theCodePolicy := workSession spec codePolicy.
	^ '[ :theImagesRunClass :hasPackage | | aDecision |
	aDecision := ' , (theCodePolicy loadDecisionSourceWithDigest: export digest)
		, ' value: theImagesRunClass.
	aDecision = #refuse ifTrue: [ Error signal: ('
		, theCodePolicy refusalTextSource
		, ' value: theImagesRunClass) ].
	aDecision = #load
		ifTrue: [ ' , theNames printString
		, ' ]
		ifFalse: [ '
		, (theNames reject: [ :each | theWorkbenchNames includes: each ]) asArray
				printString , ' reject: hasPackage ] ]'
]

{ #category : 'accessing' }
GtLStartupScript >> contents [
	| aHost |
	aHost := workSession environment host.
	workSession spec codePolicy isResolved
		ifFalse: [ ^ self
				error: 'the code policy is not known: ' , workSession spec codePolicy problem ].
	^ self template
		format: (Dictionary new
				at: 'session' put: workSession name;
				at: 'codeDirectory' put: (aHost nativePathOf: export directory) printString;
				at: 'digest' put: export digest;
				at: 'codePolicy' put: self codePolicySource;
				at: 'optionalPackages' put: self optionalPackagesSource;
				at: 'agentImagePackage' put: GtLStartupRun package name asString;
				at: 'formerPackages'
					put: GtLWorkbenchPackages formerPackageNames printString;
				at: 'protocolVersion' put: GtLImageStatus protocolVersion printString;
				at: 'currentProcessId' put: aHost processes currentProcessIdSource;
				at: 'heartbeatSeconds'
					put: workSession workbench settings heartbeatPeriod asSeconds printString;
				at: 'descriptor'
					put: (aHost nativePathOf: (workSession fileNamed: GtLWorkSessionDescriptor fileName))
							printString;
				at: 'statusFile'
					put: (aHost nativePathOf: (workSession fileNamed: GtLImageStatus fileName))
							printString;
				yourself)
]

{ #category : 'accessing' }
GtLStartupScript >> export [
	^ export
]

{ #category : 'accessing' }
GtLStartupScript >> failureHandlerTemplate [
	"The handler of the startup script, a block of one argument (the error): it writes a failed status whose cause is the descriptor's startOperation, read from session.json itself, since the workbench code may not be loaded. It needs the keys descriptor, statusFile, protocolVersion and currentProcessId."

	^ '[ :anError | | aCause |
		aCause := [ (NeoJSONReader fromString: {descriptor} asFileReference contents) at: ''startOperation'' ifAbsent: [ nil ] ]
			on: Error do: [ :aReadError | nil ].
		{statusFile} asFileReference
			ensureDelete;
			writeStreamDo: [ :aStream |
				aStream nextPutAll: (NeoJSONWriter toString: (Dictionary new
					at: ''state'' put: ''failed'';
					at: ''protocolVersion'' put: {protocolVersion};
					at: ''cause'' put: aCause;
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
					yourself)) ] ]'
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
		question: 'What exactly does the agent image run at start?';
		text: [ export digest
				ifNil: [ 'not exported yet: send #write' ]
				ifNotNil: [ self contents ] ]
]

{ #category : 'writing' }
GtLStartupScript >> optionalPackagesSource [
	"The source of the block the startup script evaluates with the packages to load and a test of whether the image has a class: it answers them less every optional agent-image package whose classes the image lacks (GtLWorkbenchPackages class>>#optionalAgentImagePackages), so an image without Beacon skips Operations-Beacon. Plain code that an image without the workbench runs."

	^ '[ :theNames :hasClass | | theOptional |
	theOptional := '
		, (GtLWorkbenchPackages optionalAgentImagePackages
				collect: [ :each | 
					{each key.
						each value} ]) asArray printString
		, '.
	theNames reject: [ :aName |
		theOptional anySatisfy: [ :each |
			each first = aName and: [ (each second allSatisfy: hasClass) not ] ] ] ]'
]

{ #category : 'initialization' }
GtLStartupScript >> setWorkSession: aWorkSession [
	workSession := aWorkSession.
	export := GtLBootstrapExport
			packageNames: aWorkSession spec bootstrapPackages
			exportsDirectory: aWorkSession workbench layout exportsDirectory
			exporter: aWorkSession environment packageExporter
			host: aWorkSession environment host
]

{ #category : 'accessing' }
GtLStartupScript >> template [
	"The script asks the code policy which bootstrap packages to load (codePolicySource), skips an optional agent-image package whose classes the image lacks (optionalPackagesSource: Operations-Beacon in an image without Beacon), and loads them with one loader (a class that moved between them is never left half-moved), then drops the pragmas of the classes the load made obsolete, as a load over older workbench code does (else lists collected from pragmas, such as the file formats, hold the old methods too); the digest is set when the workbench code was loaded. Then it runs the startup steps of the descriptor. A failure, a refusal of the code policy too, is written as a failed status so the workbench image does not wait for the timeout; it names the descriptor's startOperation as its cause, read from session.json itself (the workbench code may not be loaded), so the Start that waits takes it (failureHandlerTemplate)."

	^ '"Written by the workbench for the work session {session}. The image runs it at every start."
[ | codeDirectory thePackagesToLoad |
codeDirectory := {codeDirectory} asFileReference.
thePackagesToLoad := {codePolicy}
	value: (Smalltalk at: #GtLStartupRun ifAbsent: [ nil ])
	value: [ :aName | (aName asPackageIfAbsent: [ nil ]) notNil ].
thePackagesToLoad := {optionalPackages}
	value: thePackagesToLoad
	value: [ :aClassName | Smalltalk globals includesKey: aClassName ].
thePackagesToLoad ifNotEmpty: [
	| aLoader |
	aLoader := MCMultiPackageLoader new.
	thePackagesToLoad do: [ :aName |
		aLoader updatePackage: (MCPackage named: aName) withSnapshot: (TonelReader on: codeDirectory fileName: aName) snapshot ].
	(thePackagesToLoad includes: ''{agentImagePackage}'') ifTrue: [
		{formerPackages} do: [ :aName |
			(aName asPackageIfAbsent: [ nil ]) ifNotNil: [
				aLoader updatePackage: (MCPackage named: aName) withSnapshot: MCSnapshot empty ] ] ].
	[ aLoader load ] on: Warning do: [ :aWarning | aWarning resume ].
	(Pragma respondsTo: #pragmaCache) ifTrue: [
		Pragma pragmaCache do: [ :thePragmas |
			(thePragmas select: [ :each | each methodClass instanceSide isObsolete ])
				do: [ :each | thePragmas remove: each ] ] ] ].
(thePackagesToLoad includes: ''{agentImagePackage}'')
	ifTrue: [ (Smalltalk at: #GtLStartupRun) loadedCodeDigest: ''{digest}'' ].
(Smalltalk at: #GtLStartupRun) runFromDescriptorFile: {descriptor} asFileReference heartbeatPeriod: {heartbeatSeconds} seconds ]
	on: Error
	do: ' , self failureHandlerTemplate
		, '
'
]

{ #category : 'accessing' }
GtLStartupScript >> workbenchPackageNames [
	"The workbench's own packages, the baseline's and the former ones (GtLWorkbenchPackages): they follow the code policy; the other bootstrap packages (of client steps and writers) are loaded where the image lacks them."

	^ GtLWorkbenchPackages workbenchPackageNames
]

{ #category : 'writing' }
GtLStartupScript >> write [
	export ensureExported.
	workSession environment host
		write: self contents withUnixLineEndings
		to: self file.
	^ self file
]
