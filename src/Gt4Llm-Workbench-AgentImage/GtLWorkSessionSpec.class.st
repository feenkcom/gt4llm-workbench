"
I am the spec of one work session: what its agent image and its agent are made of, as typed strategies, kept as a snapshot in session.json ({{gtClass:GtLWorkSessionDescriptor}}).

The workbench image makes me from a profile and the user's choices when it creates the work session. After that I am only read back from session.json, in the workbench image and in the agent image, and never rebuilt from the profile. I have two halves, one per process that uses it: {{gtClass:GtLAgentImageSpec}}, what the agent image reads and runs, and {{gtClass:GtLAgentSpec}}, what the workbench image starts. I keep what belongs to neither: the profile I came from, the lifecycle hooks the workbench image runs, and whether the agent image manages work sessions itself.

Rules:
- Every strategy is persisted as its role, type and parameters ({{gtClass:GtLTypedRecord}}), never as a class name unless its class declares no type ({{gtMethod:GtLWorkSessionSpec>>#typeProblems}}).
- A strategy that no loaded class reads, such as the agent-side strategies in an agent image, stays as it was read ({{gtClass:GtLUnresolvedRecord}}) and is written back unchanged, and so are the keys a half does not know.
- I forward to my halves, one line each, only the readers that the UI, the scripts and the planners send me. What builds or edits a spec (a request, a profile's template, a work session) sets the half it changes ({{gtMethod:GtLWorkSessionSpec>>#agent}}, {{gtMethod:GtLWorkSessionSpec>>#image}}).

My Halves view shows the two.
"
Class {
	#name : 'GtLWorkSessionSpec',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'profileName',
		'profileDigest',
		'image',
		'agent',
		'lifecycleHooks',
		'managesSessions'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Model',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLWorkSessionSpec class >> configurationDigestScheme [
	"1: the digest of the canonical text (GtLCanonicalJson>>#digestOf:) of the agent kind's and the configuration parts' records with types. An owner of another scheme matches no configuration (GtLAgentFolder>>#isConfiguredLike:)."

	^ 1
]

{ #category : 'instance creation' }
GtLWorkSessionSpec class >> fromDictionary: aDictionary [
	^ self new readFrom: aDictionary
]

{ #category : 'accessing' }
GtLWorkSessionSpec class >> hookRoles [
	"The roles of the lifecycle hooks and of the copy source's pre-copy hooks: a record of these roles that does not read back is a problem of the work session's row, not of its descriptor."

	^ #(#lifecycleHook #preCopyHook)
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> agent [
	"What the workbench image starts (session.json agent)."

	^ agent
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> agentConfigurationProblems [
	^ image agentConfigurationProblems
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> agentEnvironment [
	^ agent environment
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> agentFolder [
	^ agent folder
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> agentFolderPolicy [
	^ agent folderPolicy
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> agentKind [
	^ agent kind
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> agentMcpServiceName [
	"The MCP service of the image a launch gives the agents unless it chooses one: the first the agents get."

	^ (self services
		detect: [ :each | each kind = #mcp and: [ (self disabledMcpServices includes: each name) not ] ]
		ifNone: [ nil ]) ifNotNil: [ :aService | aService name ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> allStrategies [
	^ image strategies , self lifecycleHooks , agent strategies
]

{ #category : 'converting' }
GtLWorkSessionSpec >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> bootstrapPackages [
	^ image bootstrapPackages
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> chosenCodePolicy [
	^ image chosenCodePolicy
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> codePolicy [
	^ image codePolicy
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> configurationDigest [
	^ agent configurationDigest
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> configurationParts [
	^ agent configurationParts
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> controlChannelKind [
	^ image controlChannelKind
]

{ #category : 'converting' }
GtLWorkSessionSpec >> dictionaryWithImage: anImageDictionary [
	"Grouped by process: image is what the agent image reads and runs, agent what the workbench image starts."

	^ OrderedDictionary new
		at: 'profile'
			put: (OrderedDictionary new
					at: 'name' put: profileName;
					at: 'digest' put: profileDigest;
					yourself);
		at: 'image' put: anImageDictionary;
		at: 'agent' put: agent asDictionary;
		at: 'lifecycleHooks'
			put: (self lifecycleHooks collect: [ :each | each asSpecDictionary ]) asArray;
		at: 'managesSessions' put: self managesSessions;
		yourself
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> disabledMcpServices [
	^ agent disabledMcpServices
]

{ #category : 'gt-extensions' }
GtLWorkSessionSpec >> gtHalvesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Halves';
		priority: 5;
		question: 'What does this spec give the agent image, the agent and the workbench image, as session.json groups it?';
		items: [ {'image (the agent image reads and runs)' -> image.
				'agent (the workbench image starts)' -> agent.
				'lifecycle hooks (the workbench image runs)' -> self lifecycleHooks.
				'profile' -> (profileName ifNil: [ 'none' ])} ];
		column: 'Part' text: [ :each | each key ];
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionSpec >> gtJsonFor: aView [
	<gtView>
	^ aView textEditor
		title: 'JSON';
		priority: 20;
		question: 'What exactly is persisted for this spec in session.json?';
		aptitude: BrGlamorousCodeEditorAptitude;
		text: [ self jsonString ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionSpec >> gtStrategiesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Strategies';
		priority: 10;
		question: 'Which strategies will this work session use, under which role and type are they persisted, and are all their classes loaded?';
		items: [ self allStrategies flatCollect: [ :each | each withAllSubRecords ] ];
		column: 'Strategy' text: [ :each | each label ];
		column: 'Role'
			text: [ :each | each roleName ]
			width: 130;
		column: 'Type'
			text: [ :each | 
				each jsonType
					ifNil: [ each typeProblem
							ifNil: [ '' ]
							ifNotNil: [ '(its class name)' asRopedText foreground: Color orange ] ] ]
			width: 130;
		column: 'Class'
			text: [ :each | 
				each isResolved
					ifTrue: [ each class name ]
					ifFalse: [ 'not resolved' asRopedText foreground: Color red ] ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> image [
	"What the agent image reads and runs (session.json image)."

	^ image
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> imageSideStrategyProblems [
	^ image imageSideStrategyProblems
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> imageSource [
	^ image source
]

{ #category : 'private' }
GtLWorkSessionSpec >> imageSpecClass [
	"The class of my image half; an example of an image without the workbench's baseline reads it as a fake."

	^ GtLAgentImageSpec
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> initialWorlds [
	^ image initialWorlds
]

{ #category : 'initialization' }
GtLWorkSessionSpec >> initialize [
	super initialize.
	image := GtLAgentImageSpec new.
	agent := GtLAgentSpec new
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> jsonString [
	^ GtLCanonicalJson textOf: self asDictionary
]

{ #category : 'converting' }
GtLWorkSessionSpec >> keepUnknownKeysOf: aDictionary [
	"As the trait's, besides my dictionary with the client packages as read: a read needs no baseline (keptClientPackages)."

	unknownKeys := GtLUnknownKeys
			unknownIn: aDictionary
			besides: self knownDictionary
			except: self keysReadButNotWritten
]

{ #category : 'converting' }
GtLWorkSessionSpec >> knownDictionary [
	"My dictionary as written, with the client packages as read: a read needs no baseline (GtLAgentImageSpec>>#keptClientPackages)."

	^ self dictionaryWithImage: image knownDictionary
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> lifecycleHooks [
	^ lifecycleHooks ifNil: [ lifecycleHooks := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> lifecycleHooks: aValue [
	lifecycleHooks := aValue
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> managesSessions [
	^ managesSessions ifNil: [ managesSessions := false ]
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> mcpServers [
	^ agent mcpServers
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> preCopyHooks [
	^ image preCopyHooks
]

{ #category : 'printing' }
GtLWorkSessionSpec >> printOn: aStream [
	aStream
		nextPutAll: 'Spec from ';
		nextPutAll: (profileName ifNil: [ '(no profile)' ])
]

{ #category : 'validating' }
GtLWorkSessionSpec >> problemsFor: aContext [
	^ self allStrategies flatCollect: [ :each | each problemsFor: aContext ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> profileDigest: aValue [
	profileDigest := aValue
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> profileName [
	^ profileName
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> profileName: aValue [
	profileName := aValue
]

{ #category : 'converting' }
GtLWorkSessionSpec >> readFrom: aDictionary [
	| aProfile theTypes |
	theTypes := GtLRecordTypes new.
	aProfile := aDictionary at: 'profile' ifAbsent: [ Dictionary new ].
	profileName := aProfile at: 'name' ifAbsent: [ nil ].
	profileDigest := aProfile at: 'digest' ifAbsent: [ nil ].
	image := self imageSpecClass
			readFrom: (aDictionary at: 'image' ifAbsent: [ Dictionary new ])
			types: theTypes.
	agent := GtLAgentSpec
			readFrom: (aDictionary at: 'agent' ifAbsent: [ Dictionary new ])
			types: theTypes.
	lifecycleHooks := theTypes
			recordsFrom: (aDictionary at: 'lifecycleHooks' ifAbsent: [ nil ])
			role: #lifecycleHook.
	managesSessions := aDictionary at: 'managesSessions' ifAbsent: [ false ].
	self keepUnknownKeysOf: aDictionary
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> runMode [
	^ agent runMode
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> serviceNamed: aName [
	^ image serviceNamed: aName
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> services [
	^ image services
]

{ #category : 'copying' }
GtLWorkSessionSpec >> snapshot [
	^ self class fromDictionary: self asDictionary
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> startupSteps [
	^ image startupSteps
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> terminalApplication [
	^ agent terminalApplication
]

{ #category : 'validating' }
GtLWorkSessionSpec >> typeProblems [
	"The strategies whose class declares no type of its own (a client's subclass): they are written by their class name and read back only while that class is loaded under that name. The work session still runs; the client package should declare a type."

	| theProblems |
	theProblems := OrderedCollection new.
	(self allStrategies flatCollect: [ :each | each withAllSubRecords ])
		do: [ :each | 
			each typeProblem
				ifNotNil: [ :aProblem | (theProblems includes: aProblem) ifFalse: [ theProblems add: aProblem ] ] ].
	^ theProblems asArray
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> unresolvedStrategies [
	"Transitive: an unresolved copy plan or pre-copy hook inside a resolved image source is a problem of the spec too."

	^ (self allStrategies flatCollect: [ :each | each withAllSubRecords ])
		reject: [ :each | each isResolved ]
]

{ #category : 'delegating' }
GtLWorkSessionSpec >> vmMode [
	^ image vmMode
]

{ #category : 'converting' }
GtLWorkSessionSpec >> writtenDictionary [
	^ self dictionaryWithImage: image asDictionary
]
