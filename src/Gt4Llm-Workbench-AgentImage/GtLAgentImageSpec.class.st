"
I am the agent image half of a work session spec ({{gtClass:GtLWorkSessionSpec}}): what the agent image reads and runs, the `image` key of its record.

I hold the image source, the code policy ({{gtClass:GtLCodePolicy}}), the services ({{gtClass:GtLServiceSpec}}), the startup steps ({{gtClass:GtLStartupAction}}), the control channel, the VM mode, the initial worlds and the client packages. {{gtMethod:GtLAgentImageSpec>>#bootstrapPackages}} derives the packages a fresh agent image loads: the agent-image packages of the workbench's baseline ({{gtClass:GtLWorkbenchPackages}}), the client packages, and the package of every image-side strategy, so a client's startup step brings its own package. {{gtMethod:GtLAgentImageSpec>>#imageSideStrategyProblems}} and {{gtMethod:GtLAgentImageSpec>>#agentConfigurationProblems}} say why such steps cannot run as they stand. My Packages view lists the packages an agent image gets.
"
Class {
	#name : 'GtLAgentImageSpec',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'source',
		'codePolicy',
		'vmMode',
		'initialWorlds',
		'clientPackages',
		'services',
		'startupSteps',
		'controlChannelKind'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Model',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLAgentImageSpec class >> readFrom: aDictionary types: theTypes [
	^ self new readFrom: aDictionary types: theTypes
]

{ #category : 'accessing' }
GtLAgentImageSpec >> addStartupStepBeforeAgentConfiguration: aStep [
	"A step added to a work session goes before the first step that writes the agent configuration, so that its entries name the port the step binds."

	| theSteps anIndex |
	theSteps := self startupSteps asOrderedCollection copy.
	anIndex := theSteps findFirst: [ :each | each isAgentConfigurationStep ].
	anIndex = 0
		ifTrue: [ theSteps add: aStep ]
		ifFalse: [ theSteps add: aStep beforeIndex: anIndex ].
	self startupSteps: theSteps
]

{ #category : 'validating' }
GtLAgentImageSpec >> agentConfigurationProblems [
	"Why the steps that write the agent folder cannot run as they stand: one before a step that starts an MCP service of the image (its entries would not name the port that service binds), a writer whose code the agent image does not get, two steps with writers of one type (they would share one record of the folder). A step alone says its own problems (problemsFor:)."

	| theProblems theSteps theTypes |
	theProblems := OrderedCollection new.
	theSteps := self startupSteps asArray.
	theTypes := Bag new.
	theSteps
		doWithIndex: [ :aStep :anIndex | 
			aStep isAgentConfigurationStep
				ifTrue: [ ((theSteps allButFirst: anIndex)
						select: [ :each | self startsAnMcpService: each ])
						do: [ :each | 
							theProblems
								add: aStep label , ' runs before ' , each label
										, ': move it after the steps that start the MCP services, so that its entries name the ports they bind' ].
					(aStep writer notNil and: [ aStep writer isResolved ])
						ifTrue: [ (self imageGetsCodeOfPackageNamed: aStep writer class package name)
								ifFalse: [ theProblems
										add: 'the agent image does not get the code of ' , aStep writer label , ' (package '
												, aStep writer class package name , ')' ].
							theTypes add: aStep writer class jsonType ] ] ].
	theTypes asSet
		do: [ :aType | 
			(theTypes occurrencesOf: aType) > 1
				ifTrue: [ theProblems
						add: 'two steps write the agent configuration with a writer of type ' , aType
								, ': the agent image keeps one record of the folder per work session and writer type' ] ].
	^ theProblems asArray
]

{ #category : 'converting' }
GtLAgentImageSpec >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'packages' }
GtLAgentImageSpec >> bootstrapPackages [
	"The packages a fresh agent image loads, derived each time: the agent-image packages of the workbench's baseline (GtLWorkbenchPackages), the client packages I name (keptClientPackages), and the package of every image-side strategy that is not a workbench package (imageSideStrategyProblems names one that is). So a client step cannot be lost, nor pull the workbench into an agent image, and a spec read back gets the agent-image packages of the workbench image that starts it."

	| theNames |
	theNames := self workbenchPackages agentImagePackageNames asOrderedCollection.
	self keptClientPackages
		, (self imageSideStrategies collect: [ :each | each class package name asString ])
				asArray
		do: [ :aName | 
			((theNames includes: aName)
				or: [ self isWorkbenchPackageAgentImagesDoNotLoad: aName ])
				ifFalse: [ theNames add: aName ] ].
	^ theNames
]

{ #category : 'accessing' }
GtLAgentImageSpec >> chosenCodePolicy [
	"The code policy I name, or nil: a profile template that leaves it to the image source (GtLWorkSessionRequest>>codePolicy)."

	^ codePolicy
]

{ #category : 'accessing' }
GtLAgentImageSpec >> clientPackages [
	"The client packages I name, which a fresh agent image loads after the agent-image packages (bootstrapPackages). session.json keeps them under clientPackages, less any workbench package (keptClientPackages)."

	^ clientPackages ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLAgentImageSpec >> clientPackages: aCollection [
	clientPackages := aCollection
]

{ #category : 'accessing' }
GtLAgentImageSpec >> codePolicy [
	"How the workbench code reaches the agent image; when I name none, it takes the workbench image's code."

	^ codePolicy ifNil: [ GtLWorkbenchImageCodePolicy new ]
]

{ #category : 'accessing' }
GtLAgentImageSpec >> codePolicy: aCodePolicy [
	codePolicy := aCodePolicy
]

{ #category : 'accessing' }
GtLAgentImageSpec >> controlChannelKind [
	^ controlChannelKind
]

{ #category : 'converting' }
GtLAgentImageSpec >> dictionaryWithClientPackages: theNames [
	| aDictionary |
	aDictionary := OrderedDictionary new
			at: 'source' put: (source ifNotNil: [ :aSource | aSource asSpecDictionary ]);
			at: 'vmMode' put: self vmMode;
			at: 'initialWorlds' put: self initialWorlds;
			at: 'clientPackages' put: theNames;
			yourself.
	codePolicy
		ifNotNil: [ aDictionary at: 'codePolicy' put: codePolicy asSpecDictionary ].
	^ aDictionary
		at: 'services'
			put: (self services collect: [ :each | each asSpecDictionary ]) asArray;
		at: 'startupSteps'
			put: (self startupSteps collect: [ :each | each asSpecDictionary ]) asArray;
		at: 'controlChannel'
			put: (controlChannelKind ifNotNil: [ :aKind | aKind asSpecDictionary ]);
		yourself
]

{ #category : 'gt-extensions' }
GtLAgentImageSpec >> gtJsonFor: aView [
	<gtView>
	^ aView textEditor
		title: 'JSON';
		priority: 20;
		question: 'What is persisted of the agent image under image in session.json?';
		aptitude: BrGlamorousCodeEditorAptitude;
		text: [ GtLCanonicalJson textOf: self asDictionary ]
]

{ #category : 'gt-extensions' }
GtLAgentImageSpec >> gtPackagesFor: aView [
	<gtView>
	^ aView list
		title: 'Packages';
		priority: 15;
		question: 'Which packages does a fresh agent image load for this spec, in which order?';
		items: [ self bootstrapPackages ]
]

{ #category : 'packages' }
GtLAgentImageSpec >> imageGetsCodeOfPackageNamed: aPackageName [
	"Whether the agent image runs with the code of the package: the startup script loads every bootstrap package, or, when the image keeps its workbench code, the bootstrap packages the image lacks."

	^ self bootstrapPackages includes: aPackageName
]

{ #category : 'packages' }
GtLAgentImageSpec >> imageSideStrategies [
	"The strategies the agent image runs itself, with those they hold (the writer of a step); an unresolved one is a problem of the spec already."

	^ (self startupSteps select: [ :each | each isResolved ])
		flatCollect: [ :each | each withAllSubRecords select: [ :aStrategy | aStrategy isResolved ] ]
]

{ #category : 'validating' }
GtLAgentImageSpec >> imageSideStrategyProblems [
	"An image-side strategy whose class is in a workbench package that agent images do not load (Gt4Llm-Workbench, say) would be lost in the agent image or pull the workbench into it: it is a problem of the spec, not a bootstrap package."

	self workbenchPackages hasBaseline ifFalse: [ ^ #() ].
	^ (self imageSideStrategies
		select: [ :each | self isWorkbenchPackageAgentImagesDoNotLoad: each class package name asString ])
		collect: [ :each | 
			each class name , ' is in ' , each class package name
				, ', which agent images do not load: a client step belongs in a package of its own' ]
]

{ #category : 'accessing' }
GtLAgentImageSpec >> initialWorlds [
	^ initialWorlds ifNil: [ initialWorlds := #none ]
]

{ #category : 'accessing' }
GtLAgentImageSpec >> initialWorlds: aSymbol [
	initialWorlds := aSymbol
]

{ #category : 'packages' }
GtLAgentImageSpec >> isWorkbenchPackageAgentImagesDoNotLoad: aPackageName [
	^ self workbenchPackages hasBaseline
		and: [ (self workbenchPackages packageNames includes: aPackageName)
				and: [ (self workbenchPackages agentImagePackageNames includes: aPackageName) not ] ]
]

{ #category : 'converting' }
GtLAgentImageSpec >> keepUnknownKeysOf: aDictionary [
	"As the trait's, besides my dictionary with the client packages as read: a read needs no baseline (keptClientPackages)."

	unknownKeys := GtLUnknownKeys
			unknownIn: aDictionary
			besides: self knownDictionary
			except: self keysReadButNotWritten
]

{ #category : 'packages' }
GtLAgentImageSpec >> keptClientPackages [
	"The client packages less the workbench's own: an agent image gets those as agent-image packages or as the package of an image-side strategy, so a spec that named one would keep bootstrapping it after the workbench stops needing it. An image without the workbench's baseline, as an agent image that loaded only the agent-image packages, keeps them as read."

	self workbenchPackages hasBaseline ifFalse: [ ^ self clientPackages asArray ].
	^ (self clientPackages
		reject: [ :each | self workbenchPackages packageNames includes: each ])
		asArray
]

{ #category : 'converting' }
GtLAgentImageSpec >> knownDictionary [
	"My dictionary as written, with the client packages as read: a read needs no baseline (keptClientPackages)."

	^ self dictionaryWithClientPackages: self clientPackages asArray
]

{ #category : 'accessing' }
GtLAgentImageSpec >> preCopyHooks [
	"The pre-copy hooks of my image source: a copy source has them, the other sources none, and an image source that does not read back has none."

	(source isNil or: [ source isResolved not ]) ifTrue: [ ^ #() ].
	^ source preCopyHooks
]

{ #category : 'printing' }
GtLAgentImageSpec >> printOn: aStream [
	aStream nextPutAll: 'Agent image spec'.
	source
		ifNotNil: [ aStream
				nextPutAll: ' from ';
				nextPutAll: source label ]
]

{ #category : 'converting' }
GtLAgentImageSpec >> readFrom: aDictionary types: theTypes [
	source := theTypes
			recordFrom: (aDictionary at: 'source' ifAbsent: [ nil ])
			role: #imageSource.
	vmMode := (aDictionary at: 'vmMode' ifAbsent: [ #headless ]) asSymbol.
	initialWorlds := (aDictionary at: 'initialWorlds' ifAbsent: [ #none ]) asSymbol.
	clientPackages := (aDictionary at: 'clientPackages' ifAbsent: [ #() ])
			asOrderedCollection.
	codePolicy := theTypes
			recordFrom: (aDictionary at: 'codePolicy' ifAbsent: [ nil ])
			role: #codePolicy.
	services := theTypes
			recordsFrom: (aDictionary at: 'services' ifAbsent: [ nil ])
			role: #service.
	startupSteps := theTypes
			recordsFrom: (aDictionary at: 'startupSteps' ifAbsent: [ nil ])
			role: #startupStep.
	controlChannelKind := theTypes
			recordFrom: (aDictionary at: 'controlChannel' ifAbsent: [ nil ])
			role: #controlChannel.
	self keepUnknownKeysOf: aDictionary
]

{ #category : 'accessing' }
GtLAgentImageSpec >> serviceNamed: aName [
	^ self services detect: [ :each | each name = aName ] ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLAgentImageSpec >> services [
	^ services ifNil: [ services := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLAgentImageSpec >> services: aCollection [
	services := aCollection
]

{ #category : 'accessing' }
GtLAgentImageSpec >> source [
	"Where the agent image comes from (GtLImageSource)."

	^ source
]

{ #category : 'accessing' }
GtLAgentImageSpec >> source: anImageSource [
	source := anImageSource
]

{ #category : 'validating' }
GtLAgentImageSpec >> startsAnMcpService: aStep [
	^ self services
		anySatisfy: [ :each | each kind = #mcp and: [ aStep startsService: each name ] ]
]

{ #category : 'accessing' }
GtLAgentImageSpec >> startupSteps [
	^ startupSteps ifNil: [ startupSteps := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLAgentImageSpec >> startupSteps: aCollection [
	startupSteps := aCollection
]

{ #category : 'accessing' }
GtLAgentImageSpec >> strategies [
	^ (OrderedCollection new
		addAll: {source.
				codePolicy};
		addAll: self services;
		addAll: self startupSteps;
		add: controlChannelKind;
		yourself) reject: [ :each | each isNil ]
]

{ #category : 'accessing' }
GtLAgentImageSpec >> vmMode [
	^ vmMode ifNil: [ vmMode := #headless ]
]

{ #category : 'accessing' }
GtLAgentImageSpec >> vmMode: aSymbol [
	vmMode := aSymbol
]

{ #category : 'packages' }
GtLAgentImageSpec >> workbenchPackages [
	^ GtLWorkbenchPackages
]

{ #category : 'converting' }
GtLAgentImageSpec >> writtenDictionary [
	^ self dictionaryWithClientPackages: self keptClientPackages
]
