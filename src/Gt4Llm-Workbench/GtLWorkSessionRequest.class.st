"
I am what the user asks for when making a new work session: a profile, a title, a first prompt, an optional folder name and a draft spec.

The draft spec starts as a copy of the profile's template. The edits of those parts are {{gtMethod:GtLWorkSessionRequest>>#profile:}} (a profile from {{gtMethod:GtLWorkbench>>#profileNamed:}}; the draft starts again from its template), {{gtMethod:GtLWorkSessionRequest>>#title:}}, {{gtMethod:GtLWorkSessionRequest>>#prompt:}} and {{gtMethod:GtLWorkSessionRequest>>#folderName:}}.

The New session form edits me, and so can a script or a client's own UI, with the same edits: every field of the form is one of my intention-revealing edits, such as useAgentKindChoice:, useRunModeChoice:, useWindowChoice:, claudeModel: or continueConversationWithId:. {{gtMethod:GtLWorkbench>>#newRequest}} starts one from the default profile; the profile itself is never edited.

A release image source holds a rule ({{gtClass:GtLReleaseChoice}}): the latest GT release, this workbench image's, a fixed tag, or the workbench setting's, as the built-in profiles name. My draft keeps the rule; {{gtMethod:GtLWorkSessionRequest>>#spec}} resolves it to the tag it gives at that moment, so a draft kept for days never holds an old tag ({{gtMethod:GtLWorkSessionRequest>>#useReleaseChoice:}}, {{gtMethod:GtLWorkSessionRequest>>#resolvedImageSource}}). The form's release box types a tag ({{gtMethod:GtLWorkSessionRequest>>#useTypedRelease:}}); a script names one ({{gtMethod:GtLWorkSessionRequest>>#useReleaseImage:}}), and the spec says which ({{gtMethod:GtLReleaseImageSource>>#origin}}).

- Every edit answers me, so edits cascade. An edit that cannot apply changes nothing and stays one of my problems ({{gtClass:GtLRequestProblem}}), labelled by its part, until that part is edited or replaced; {{gtMethod:GtLWorkSessionRequest>>#lastRefusal}} answers it at once, {{gtMethod:GtLWorkSessionRequest>>#forgetRefusals}} clears them.
- {{gtMethod:GtLWorkSessionRequest>>#offeredChoicesOf:}} lists what each choice edit takes now, following the request: a Codex request offers no Claude Code choice, and the setup choices are only those the workbench offers.
- {{gtMethod:GtLWorkSessionRequest>>#validate}} asks every strategy, the naming policy and the port allocator; Create is refused while there is a problem. {{gtMethod:GtLWorkSessionRequest>>#notes}} tells what should be seen without refusing Create.
- A profile's Default shared agent folder is taken only when this request's folder configuration fits it, judged when the request is made and after each edit of its folder configuration; a plan made before such an edit is stale ({{gtMethod:GtLWorkSessionCreatePlan>>#isStale}}), so its Run is refused, and a folder another work session configured since, with no edit, is a refusal at Create; otherwise the request takes a new folder of its own and a note says why ({{gtMethod:GtLWorkSessionRequest>>#fitTheDefaultAgentFolder}}).
- {{gtMethod:GtLWorkSessionRequest>>#spec}} is the resolved spec, a snapshot that later edits never reach; {{gtMethod:GtLWorkSessionRequest>>#createPlan}} shows the exact Create, including bringing in a conversation to continue, before {{gtMethod:GtLWorkbench>>#create:}} runs it. The plan names the work session: the name is chosen when the plan is made, kept while it stays free, and is the work session's id from its first journal line on ({{gtMethod:GtLWorkSessionRequest>>#sessionNameNoting:}}); a name taken between the plan and its Run refuses the Run ({{gtMethod:GtLWorkbench>>#create:previewed:}}).
"
Class {
	#name : 'GtLWorkSessionRequest',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'profile',
		'title',
		'prompt',
		'explicitPorts',
		'addedMcpServers',
		'folderName',
		'conversationChoice',
		'conversationToContinue',
		'conversationTitle',
		'keepsOriginalTranscript',
		'codePolicy',
		'refusals',
		'lastRefusal',
		'agentPartsSetAside',
		'kindsSetAside',
		'draftSpec',
		'chosenName',
		'usesTheDefaultAgentFolder',
		'defaultAgentFolderNote'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'private - refusals' }
GtLWorkSessionRequest class >> claudeParts [
	^ #(#claudeSetup #claudeFolder #claudeContextSize #claudeEffort #claudeLanguage #claudeModel #claudeUltracode #permissionMode #leaveToAgentFolder #claudeMemory)
		, self claudeSetupParts
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest class >> claudeSetupParts [
	"The parts of a Claude setup: choosing another setup replaces them."

	^ #(#bedrockModelIds #bedrockAwsProfile #bedrockAwsRegion #bedrockSettingsFile #bedrockAuthRefreshCommand)
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest class >> codexParts [
	^ #(#codexSetup #codexHome #codexModel #codexReasoningEffort #codexApprovalPolicy #codexSandbox #codexWebSearch #codexMemories)
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest class >> labelOfPart: aPart [
	"As the New session form names the part: the source of a refusal."

	(self claudeParts includes: aPart) ifTrue: [ ^ 'Claude Code' ].
	(self codexParts includes: aPart) ifTrue: [ ^ 'Codex' ].
	^ {#agent -> 'Agent'.
		#imageSource -> 'Image'.
		#window -> 'Window'.
		#codePolicy -> 'Agent image code'.
		#configurationPart -> 'Agent folder'.
		#agentEnvironment -> 'Agent environment'.
		#mcpDelivery -> 'MCP delivery'.
		#mcpServer -> 'MCP servers'.
		#addedMcpServer -> 'MCP servers'.
		#port -> 'Ports'.
		#service -> 'Services'} asDictionary at: aPart
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest class >> partsReplacedBy: aPart [
	"Choosing another agent, or another Claude setup, replaces the parts under it: their refusals go."

	aPart = #agent
		ifTrue: [ ^ self claudeParts , self codexParts
				, #(#mcpDelivery #agentEnvironment #configurationPart) ].
	aPart = #claudeSetup ifTrue: [ ^ self claudeSetupParts ].
	^ #()
]

{ #category : 'accessing' }
GtLWorkSessionRequest class >> titleFromPrompt: aString [
	| aLine |
	aLine := aString lines
			ifEmpty: [ '' ]
			ifNotEmpty: [ :theLines | theLines first trimBoth ].
	^ aLine size > 40 ifTrue: [ (aLine first: 40) , '…' ] ifFalse: [ aLine ]
]

{ #category : 'instance creation' }
GtLWorkSessionRequest class >> workbench: aWorkbench profile: aProfile [
	^ self new setWorkbench: aWorkbench profile: aProfile
]

{ #category : 'private - agent' }
GtLWorkSessionRequest >> addAgent: anAgentKind runMode: aRunMode [
	"A request without an agent gets the defaults of a profile's agent (GtLWorkbenchProfile class>>#addAgent:to:) in aRunMode, and then what no agent owns of the agent it had before (setAsideTheAgentParts). Answers why it is refused, or nil."

	(aRunMode refusalToRun: anAgentKind) ifNotNil: [ :aReason | ^ aReason ].
	anAgentKind
		completeIn: workbench
		environment: (agentPartsSetAside ifNil: [ draftSpec ]) agentEnvironment.
	GtLWorkbenchProfile addAgent: anAgentKind to: draftSpec.
	draftSpec agent runMode: aRunMode.
	agentPartsSetAside
		ifNotNil: [ :aSpec | 
			draftSpec agent
				environment: aSpec agentEnvironment;
				folderPolicy: aSpec agentFolderPolicy;
				configurationParts: aSpec configurationParts.
			agentPartsSetAside := nil ].
	^ nil
]

{ #category : 'specs' }
GtLWorkSessionRequest >> addAgentConfigurationStepTo: aSpec [
	"A spec with an agent has one step of the workbench's built-in writer, after the steps that start the MCP services and before any other step that writes the agent configuration after them, so that a client's writer finds the workbench's files in place: the agent image writes the agent configuration the workbench image rendered at every start. The step says it is not fatal, so an agent image whose code does not know the writer still becomes ready. A spec without an agent has none."

	| theSteps anIndex |
	aSpec agentKind
		ifNil: [ ^ aSpec startupSteps
				removeAll: (aSpec startupSteps select: [ :each | each writesBuiltInConfiguration ]) ].
	(aSpec startupSteps anySatisfy: [ :each | each writesBuiltInConfiguration ])
		ifTrue: [ ^ self ].
	theSteps := aSpec startupSteps asOrderedCollection copy.
	anIndex := (theSteps findLast: [ :each | aSpec image startsAnMcpService: each ])
			+ 1.
	[ anIndex <= theSteps size
		and: [ (theSteps at: anIndex) isAgentConfigurationStep not ] ]
		whileTrue: [ anIndex := anIndex + 1 ].
	theSteps
		add: ((GtLWriteAgentConfigurationAction writer: GtLWorkbenchConfigurationWriter new)
				fatal: false;
				yourself)
		beforeIndex: anIndex.
	aSpec image startupSteps: theSteps
]

{ #category : 'agent folder' }
GtLWorkSessionRequest >> addConfigurationPart: anAgentConfigurationPart [
	"A part of the agent folder, a client's for instance; the instructions and the skills have edits of their own. A part added already stays as it is."

	^ self
		edit: 'addConfigurationPart: ' , anAgentConfigurationPart label asString
		of: #configurationPart
		about: anAgentConfigurationPart label asString
		do: [ self refusalToAddConfigurationPart: anAgentConfigurationPart ]
]

{ #category : 'mcp servers' }
GtLWorkSessionRequest >> addMcpServerConfiguration: aConfiguration [
	"A server of another kind for this session, which the agents get; refused as reasonNotToAddMcpServer: says."

	^ self
		edit: 'addMcpServerConfiguration: ' , aConfiguration key asString
		of: #addedMcpServer
		do: [ (self reasonNotToAddMcpServer: aConfiguration)
				ifNil: [ self addedMcpServers add: aConfiguration.
					draftSpec agent
						mcpServers: (draftSpec mcpServers copyWith: (self copyOf: aConfiguration)).
					nil ] ]
]

{ #category : 'editing' }
GtLWorkSessionRequest >> addMcpService [
	"Another MCP server of the agent image, on a port allocated at Create unless the user types one; the image starts it at startup. Answers me."

	| aName |
	aName := 'mcp-' , (self mcpServices size + 1) printString.
	[ (draftSpec serviceNamed: aName) notNil ] whileTrue: [ aName := aName , '+' ].
	draftSpec image
		services: (draftSpec services asOrderedCollection
				add: (GtLServiceSpec new
						name: aName;
						kind: #mcp;
						option: 'serverName' put: 'gtoolkit-<port>';
						yourself);
				yourself).
	draftSpec image
		startupSteps: (draftSpec startupSteps asOrderedCollection
				add: (GtLStartMcpServerAction service: aName);
				yourself).
	^ self
]

{ #category : 'mcp servers' }
GtLWorkSessionRequest >> addedMcpServers [
	^ addedMcpServers ifNil: [ addedMcpServers := OrderedCollection new ]
]

{ #category : 'private' }
GtLWorkSessionRequest >> adoptConversationTitle: aString [
	"The title follows the chosen conversation until the user types one of their own."

	(title isEmptyOrNil or: [ title = conversationTitle ])
		ifTrue: [ title := aString ].
	conversationTitle := aString
]

{ #category : 'agent environment' }
GtLWorkSessionRequest >> agentEnvironmentVariable: aName value: aString [
	"The agent gets aString as aName at each launch; the descriptor keeps it, so it is never a secret (inherit those)."

	^ self
		edit: 'agentEnvironmentVariable:value: ' , aName asString
		of: #agentEnvironment
		do: [ (self refusalOfAgentEnvironmentVariable: aName)
				ifNil: [ draftSpec agentEnvironment at: aName literal: aString.
					nil ] ]
]

{ #category : 'accessing - agent folder' }
GtLWorkSessionRequest >> agentFolderConfigurationRefusalOf: anAgentFolder for: aSpec [
	"What differs from the folder configuration of the work session that configured anAgentFolder, and what to do. The values of the sign-in keys are each work session's own, taken from the workbench's settings, such as its Bedrock settings, when it was made, and Refresh configuration writes them again as they are: a change of those settings since is undone in the request, not in the folder."

	| theParts anOwner |
	theParts := anAgentFolder configurationDifferencesFrom: aSpec.
	anOwner := self configurationOwnerTextOf: anAgentFolder.
	^ 'the folder ' , anAgentFolder directory fullName , ' was configured by '
		, (self configurationDifferenceTextOf: anAgentFolder for: aSpec)
		, ': the work sessions on one folder share its configuration; choose the same as '
		, anOwner
		, ((theParts anySatisfy: [ :each | each beginsWith: 'sign-in keys' ])
				ifTrue: [ ' (the sign-in values it was made with, which Refresh configuration keeps: the workbench''s Bedrock settings may have changed since)' ]
				ifFalse: [ '' ])
		, ', or another folder (New folder, or another shared folder)'
]

{ #category : 'accessing - agent folder' }
GtLWorkSessionRequest >> agentFolderNoteText [
	"The form's note under the agent folder: for a shared or existing folder, who else uses it and when its configuration is written. None for a shared folder name the rule refuses: validate says why."

	| aPolicy |
	aPolicy := self agentFolderPolicy.
	aPolicy writesConfigurationAtEveryStart ifTrue: [ ^ '' ].
	^ (aPolicy isShared
		ifTrue: [ | aFolder |
			aFolder := (aPolicy folderIn: workbench layout) ifNil: [ ^ '' ].
			{(workbench layout textOf: aFolder)
					, (aFolder exists
							ifTrue: [ '' ]
							ifFalse: [ ', made at the first start that uses it' ])} ]
		ifFalse: [ #() ])
		, (self agentFolderUsersText ifEmpty: [ #() ] ifNotEmpty: [ :aText | {aText} ])
		, {'its configuration is ' , aPolicy configurationUpdateText}
		inject: ''
		into: [ :aText :each | aText ifEmpty: [ each ] ifNotEmpty: [ aText , '; ' , each ] ]
]

{ #category : 'accessing - agent folder' }
GtLWorkSessionRequest >> agentFolderPolicy [
	"The draft's agent folder policy; a new folder while none is chosen."

	^ self draftSpec agentFolderPolicy ifNil: [ GtLNewAgentFolderPolicy new ]
]

{ #category : 'settings' }
GtLWorkSessionRequest >> agentFolderPolicy: anAgentFolderPolicy [
	"An agent folder the request chooses: the setting Default shared agent folder no longer decides it (fitTheDefaultAgentFolder)."

	usesTheDefaultAgentFolder := false.
	defaultAgentFolderNote := nil.
	draftSpec agent folderPolicy: anAgentFolderPolicy
]

{ #category : 'validation' }
GtLWorkSessionRequest >> agentFolderProblemsFor: aSpec [
	"An existing agent folder whose manifest the workbench cannot read or write over is a problem of its own. A shared agent folder holds the folder configuration of the work session that configured it first (GtLAgentSpec>>#folderConfigurationDigest): another one is a problem, and so is a server name another work session writes into its .mcp.json too. The run choices (model, effort, permission mode, memory, run mode) may differ. An existing folder whose Claude settings cannot be read, or contradict a key the setup needs, the provider, is one too."

	| aFolder theProblems |
	aSpec agentKind ifNil: [ ^ #() ].
	aFolder := (self existingAgentFolderOf: aSpec) ifNil: [ ^ #() ].
	aFolder manifestProblem
		ifNotNil: [ :aProblem | 
			^ {GtLRequestProblem
					source: 'Agent folder'
					text: aProblem , ': choose a new folder'} ].
	theProblems := OrderedCollection new.
	(aFolder isConfiguredLike: aSpec)
		ifFalse: [ theProblems
				add: (GtLRequestProblem
						source: 'Agent folder'
						text: (self agentFolderConfigurationRefusalOf: aFolder for: aSpec)) ].
	theProblems addAll: (self sharedFolderServerProblemsFor: aSpec in: aFolder).
	([ aFolder claudeSettings
		readAll;
		conflictsWith: (aSpec agentKind settingsFileEntriesFor: aSpec) ]
		on: Error
		do: [ :anError | {anError messageText} ])
		do: [ :aText | theProblems add: (GtLRequestProblem source: 'Agent folder' text: aText) ].
	^ theProblems asArray
]

{ #category : 'accessing - agent folder' }
GtLWorkSessionRequest >> agentFolderUsers [
	"The work sessions with an agent whose agent folder is the one I name, in the order of their names."

	| aFolder |
	aFolder := self existingAgentFolder ifNil: [ ^ #() ].
	^ ((workbench workSessions
		select: [ :each | 
			each spec agentKind notNil
				and: [ each agentFolder notNil
						and: [ each agentFolder directory = aFolder directory ] ] ])
		asSortedCollection: [ :a :b | a name <= b name ]) asArray
]

{ #category : 'accessing - agent folder' }
GtLWorkSessionRequest >> agentFolderUsersText [
	"'shared with a, b' while other work sessions use the agent folder I name, else empty: the form's summary says it."

	^ self agentFolderUsers
		ifEmpty: [ '' ]
		ifNotEmpty: [ :theUsers | 'shared with ' , (', ' join: (theUsers collect: [ :each | each titleAndName ])) ]
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> agentHome [
	"The HOME its agent runs with: the agent home, or the one its profile sets. A typed ~ is this folder."

	^ workbench agentHomeFor: self spec
]

{ #category : 'code policy' }
GtLWorkSessionRequest >> agentImageCode [
	"What the workbench image knows of the image's workbench code before the start, from the image source."

	^ draftSpec imageSource agentImageCodeIn: workbench
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> agentKind [
	^ draftSpec agentKind
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> agentKindChoice [
	"The key of offeredChoicesOf: #agentKind the request has now."

	^ draftSpec agentKind
		ifNil: [ GtLNoAgentRunMode new formChoice ]
		ifNotNil: [ :aKind | aKind formChoice ]
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> allocatePortForService: aName [
	"Create allocates the port of that service again: the port given before, or refused, is forgotten."

	^ self
		edit: 'allocatePortForService: ' , aName asString
		of: #port
		about: (self serviceNameOrNil: aName)
		do: [ explicitPorts removeKey: aName ifAbsent: [ nil ].
			nil ]
]

{ #category : 'private' }
GtLWorkSessionRequest >> andJoin: theTexts [
	theTexts size <= 1 ifTrue: [ ^ ', ' join: theTexts ].
	^ (', ' join: theTexts allButLast) , ' and ' , theTexts last
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest >> availableMcpServerAt: aKey refusalOr: aBlock [
	"aBlock gets the available server named aKey; answers nil, or why there is none."

	^ (self availableMcpServers detect: [ :each | each key = aKey ] ifNone: [ nil ])
		ifNil: [ 'no MCP server is named ' , aKey printString , ': one of '
				, (', ' join: (self availableMcpServers collect: [ :each | each key ])) ]
		ifNotNil: [ :aServer | 
			aBlock value: aServer.
			nil ]
]

{ #category : 'mcp servers' }
GtLWorkSessionRequest >> availableMcpServers [
	"What the form lists: the image's servers, the known servers of the workbench and the servers added to me."

	| theServers |
	theServers := GtLMcpServerConfiguration allAvailableFor: draftSpec in: workbench.
	^ theServers
		, (self addedMcpServers
				reject: [ :anAdded | theServers anySatisfy: [ :each | each key = anAdded key ] ])
				asArray
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> awsRefusalOf: aName or: aBlock [
	"aBlock gets the Claude setup that uses AWS to edit; answers nil, or why there is none."

	^ self
		claudeRefusalOr: [ :aKind | 
			aKind setup usesAws
				ifTrue: [ aBlock value: aKind setup.
					nil ]
				ifFalse: [ 'the ' , GtLClaudeCodeAgentKind setupTypeNoun , ' '
						, aKind setup formChoice printString , ' has no ' , aName ] ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> bedrockAuthRefreshCommand: aStringOrNil [
	^ self
		edit: 'bedrockAuthRefreshCommand:'
		of: #bedrockAuthRefreshCommand
		do: [ self editBedrock: [ :aSetup | aSetup authRefreshCommand: aStringOrNil ] ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> bedrockAwsProfile: aStringOrNil [
	"The region and login refresh follow the profile in the AWS configuration unless they were typed."

	^ self
		edit: 'bedrockAwsProfile:'
		of: #bedrockAwsProfile
		do: [ self
				awsRefusalOf: 'AWS profile'
				or: [ :aSetup | aSetup changeAwsProfileTo: aStringOrNil in: workbench ] ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> bedrockAwsRegion: aStringOrNil [
	"The model ids of the old region follow the new one."

	^ self
		edit: 'bedrockAwsRegion:'
		of: #bedrockAwsRegion
		do: [ self
				awsRefusalOf: 'AWS region'
				or: [ :aSetup | aSetup changeAwsRegionTo: aStringOrNil in: workbench ] ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> bedrockModelId: anIdOrNil for: aFamily [
	^ self
		edit: 'bedrockModelId:for: ' , aFamily asString
		of: #bedrockModelIds
		do: [ (GtLClaudeSetup modelFamilies includes: aFamily)
				ifTrue: [ self editBedrock: [ :aSetup | aSetup modelId: anIdOrNil for: aFamily ] ]
				ifFalse: [ self unknownFamiliesText: {aFamily} ] ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> bedrockModelIds: aDictionaryOrNil [
	"The model id of each family, or none; a family Claude Code does not know is refused."

	^ self
		edit: 'bedrockModelIds:'
		of: #bedrockModelIds
		do: [ self refusalToUseBedrockModelIds: aDictionaryOrNil ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> bedrockModelIdsText: aString [
	"The form's text, family=id pairs separated by commas; a text that does not read as such is refused with the reason."

	^ self
		edit: 'bedrockModelIdsText:'
		of: #bedrockModelIds
		do: [ self refusalToUseBedrockModelIdsText: aString ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> bedrockRefusalOr: aBlock [
	"aBlock gets the Claude setup that writes Bedrock settings and answers why it refuses, or nil."

	^ self
		claudeRefusalOr: [ :aKind | 
			aKind setup writesBedrockSettings
				ifTrue: [ aBlock value: aKind setup ]
				ifFalse: [ 'the ' , GtLClaudeCodeAgentKind setupTypeNoun , ' '
						, aKind setup formChoice printString , ' writes no Bedrock settings' ] ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> bedrockSettingsFile: aRelativePath [
	"One of the agent folder's Claude settings files for the Bedrock settings: .claude/settings.local.json (the default) or .claude/settings.json, which a project may commit."

	^ self
		edit: 'bedrockSettingsFile:'
		of: #bedrockSettingsFile
		do: [ self editBedrock: [ :aSetup | aSetup settingsFile: aRelativePath ] ]
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> changesFromProfile [
	"What I name other than my profile's template, as the labels of the form's choices: the agent, how it runs, the image and, for a GT release, its rule. A run mode other than the one the profile starts in (startingRunModeChoice) is a change. The profile stays the starting point; these are the changes since."

	| aTemplate theChanges |
	aTemplate := profile template.
	theChanges := OrderedCollection new.
	(aTemplate agentKind
		ifNil: [ GtLNoAgentRunMode new formChoice ]
		ifNotNil: [ :aKind | aKind formChoice ]) = self agentKindChoice
		ifFalse: [ theChanges add: (self labelOfChoice: self agentKindChoice of: #agentKind) ].
	(self hasAgent
		and: [ aTemplate agentKind notNil
				and: [ self startingRunModeChoice ~= self runModeChoice ] ])
		ifTrue: [ theChanges add: (self labelOfChoice: self runModeChoice of: #runMode) ].
	aTemplate imageSource formChoice = draftSpec imageSource formChoice
		ifFalse: [ theChanges
				add: (self labelOfChoice: draftSpec imageSource formChoice of: #imageSource) ]
		ifTrue: [ (draftSpec imageSource formChoice = #release
				and: [ aTemplate imageSource choice ~= draftSpec imageSource choice ])
				ifTrue: [ theChanges add: 'GT release: ' , draftSpec imageSource choice label ] ].
	^ theChanges asArray
]

{ #category : 'private' }
GtLWorkSessionRequest >> choice: aChoice among: theChoices under: aClass named: aName do: aBlock [
	"aBlock gets the class under aClass that offers aChoice, when theChoices (key -> label) list it, and answers why it refuses, or nil."

	^ (theChoices anySatisfy: [ :each | each key = aChoice ])
		ifTrue: [ self
				choice: aChoice
				under: aClass
				named: aName
				do: aBlock ]
		ifFalse: [ GtLFormChoices
				refusalOf: aChoice
				among: theChoices
				named: aName ]
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest >> choice: aChoice under: aClass named: aName do: aBlock [
	"aBlock gets the class under aClass that offers aChoice and answers why it refuses, or nil; answers why no class offers aChoice otherwise."

	^ (GtLFormChoices
		classUnder: aClass
		at: aChoice
		ifNone: [ nil ])
		ifNil: [ GtLFormChoices
				refusalOf: aChoice
				under: aClass
				named: aName ]
		ifNotNil: [ :aChoiceClass | aBlock value: aChoiceClass ]
]

{ #category : 'private' }
GtLWorkSessionRequest >> choicesFrom: theValues [
	^ theValues collect: [ :each | each -> each ]
]

{ #category : 'private' }
GtLWorkSessionRequest >> choicesOfClaude: aBlock [
	"The choices of a part only Claude Code has: none for a request without it."

	^ self claudeAgentKind ifNil: [ #() ] ifNotNil: [ :aKind | aBlock value ]
]

{ #category : 'private' }
GtLWorkSessionRequest >> choicesOfCodex: aBlock [
	"The choices of a part only Codex has: none for a request without it."

	^ self codexAgentKind ifNil: [ #() ] ifNotNil: [ :aKind | aBlock value ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> claudeAgentKind [
	"The agent kind when it is Claude Code, else nil."

	^ draftSpec agentKind ifNotNil: [ :aKind | aKind claudeAgentKind ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> claudeContextSize: aKeyOrNil [
	"One of GtLClaudeCodeSettings class>>#contextSizeChoices, nil for the model's default."

	| theKeys |
	theKeys := GtLClaudeCodeSettings contextSizeChoices
			collect: [ :each | each key ].
	^ self
		edit: 'claudeContextSize:'
		of: #claudeContextSize
		do: [ (aKeyOrNil isNil or: [ theKeys includes: aKeyOrNil asSymbol ])
				ifTrue: [ self editClaude: [ :aKind | aKind settings contextSize: aKeyOrNil ] ]
				ifFalse: [ 'no context size is ' , (GtLFormChoices keyText: aKeyOrNil)
						, ': choose one of '
						, (', ' join: (theKeys collect: [ :each | GtLFormChoices keyText: each ])) ] ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> claudeEffort: aStringOrNil [
	"One of GtLClaudeCodeSettings class>>#effortChoices, nil for Claude Code's default."

	| theEfforts |
	theEfforts := GtLClaudeCodeSettings effortChoices.
	^ self
		edit: 'claudeEffort:'
		of: #claudeEffort
		do: [ (aStringOrNil isNil or: [ theEfforts includes: aStringOrNil asString ])
				ifTrue: [ self editClaude: [ :aKind | aKind settings effort: aStringOrNil ] ]
				ifFalse: [ 'no effort is ' , aStringOrNil printString , ': choose one of '
						, (', ' join: theEfforts) ] ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> claudeFolder: aPathOrNil [
	"The Claude folder as a person types it (claudeFolderOf:): ~ is the HOME of the agent, and Claude's default, ~/.claude, is stored as none, so that no CLAUDE_CONFIG_DIR is set."

	^ self
		edit: 'claudeFolder:'
		of: #claudeFolder
		do: [ | aFolder |
			aFolder := self claudeFolderOf: aPathOrNil.
			self editClaude: [ :aKind | aKind setup claudeFolder: aFolder ] ]
]

{ #category : 'validating' }
GtLWorkSessionRequest >> claudeFolderNotes [
	"A chosen Claude folder that has not been through Claude Code's first-run onboarding, named against the HOME of my agent, for a start in a Terminal, which stops at it; a run through ACP does not."

	draftSpec runModeOrNoAgent drivesTheAgentThroughAcp ifTrue: [ ^ #() ].
	^ self claudeAgentKind
		ifNil: [ #() ]
		ifNotNil: [ :aKind | 
			aKind setup claudeFolder
				ifNil: [ #() ]
				ifNotNil: [ aKind setup claudeFolderNotesForHome: self agentHome in: workbench ] ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> claudeFolderOf: aTypedPathOrNil [
	"The Claude folder that a typed path stores (GtLClaudeFolder class>>#storedPathOf:home:), against the HOME of my agent."

	^ GtLClaudeFolder storedPathOf: aTypedPathOrNil home: self agentHome
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> claudeFolderText [
	"The Claude folder my Claude Code runs with, ~/… inside the HOME of my agent; nil without Claude Code."

	^ self claudeAgentKind
		ifNotNil: [ :aKind | aKind claudeFolderTextFor: self spec in: workbench ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> claudeLanguage: aString [
	^ self
		edit: 'claudeLanguage:'
		of: #claudeLanguage
		do: [ self editClaude: [ :aKind | aKind settings language: aString ] ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> claudeLogin [
	"The login into the Claude folder my Claude Code runs with (GtLClaudeLogin): open opens its terminal; nil without Claude Code. The form offers it only where the setup offersLogin."

	^ self claudeAgentKind
		ifNotNil: [ :aKind | aKind setup loginFor: self spec in: workbench ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> claudeMemory [
	"The memory my Claude Code keeps (GtLClaudeMemory); nil without Claude Code."

	^ self claudeAgentKind ifNotNil: [ :aKind | aKind settings memory ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> claudeMemory: aString [
	"agentFolder (Claude's default), off, the name of a memory folder (<root>/memories/<name>) or an absolute path (GtLClaudeMemory class>>#fromText:in:), the keywords in any case; another text, or a file or the root as the folder, is refused with what is expected."

	^ self
		edit: 'claudeMemory:'
		of: #claudeMemory
		do: [ (GtLClaudeMemory problemOfText: aString)
				ifNil: [ | aMemory |
					aMemory := GtLClaudeMemory fromText: aString in: workbench layout.
					(aMemory directoryIn: workbench)
						ifNil: [ self editClaude: [ :aKind | aKind settings memory: aMemory ] ]
						ifNotNil: [ :aDirectory | 
							(GtLClaudeMemory problemOfFolder: aDirectory)
								ifNil: [ self editClaude: [ :aKind | aKind settings memory: aMemory ] ]
								ifNotNil: [ :aProblem | aProblem ] ] ]
				ifNotNil: [ :aProblem | aProblem ] ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> claudeModel: aStringOrNil [
	^ self
		edit: 'claudeModel:'
		of: #claudeModel
		do: [ self editClaude: [ :aKind | aKind settings model: aStringOrNil ] ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> claudePermissionMode: aPermissionModeOrKey [
	"A GtLClaudePermissionMode, or its key; usePermissionModeChoice: takes a key of offeredChoicesOf: #permissionMode."

	^ self
		edit: 'claudePermissionMode:'
		of: #permissionMode
		do: [ self refusalToUsePermissionMode: aPermissionModeOrKey ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> claudeRefusalOr: aBlock [
	"aBlock gets the Claude agent kind and answers why it refuses, or nil."

	^ self claudeAgentKind
		ifNil: [ 'the agent of this request is not Claude Code: it has no Claude settings' ]
		ifNotNil: [ :aKind | aBlock value: aKind ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> claudeSharedMemory: aString [
	"The shared memory folder the form's Shared field names: a memory folder's name or an absolute path. A memory choice typed there (off, agentFolder, on …) is refused as a folder's name, so typing never changes the choice; an empty text changes nothing."

	(aString ifNil: [ '' ]) trimBoth isEmpty ifTrue: [ ^ self ].
	^ (GtLClaudeMemory problemOfFolderText: aString trimBoth)
		ifNil: [ self claudeMemory: aString ]
		ifNotNil: [ :aProblem | 
			self
				edit: 'claudeSharedMemory:'
				of: #claudeMemory
				do: [ aProblem ] ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> claudeUltracode: aBoolean [
	^ self
		edit: 'claudeUltracode:'
		of: #claudeUltracode
		do: [ self editClaude: [ :aKind | aKind settings ultracode: aBoolean ] ]
]

{ #category : 'code policy' }
GtLWorkSessionRequest >> codePolicy [
	"How the workbench code reaches the agent image: this request's choice, else the profile template's, else the image source's default (GtLImageSource>>defaultCodePolicyIn:)."

	^ codePolicy
		ifNil: [ draftSpec chosenCodePolicy
				ifNil: [ draftSpec imageSource defaultCodePolicyIn: workbench ] ]
]

{ #category : 'code policy' }
GtLWorkSessionRequest >> codePolicyOutcome [
	self codePolicy isResolved ifFalse: [ ^ self codePolicy problem ].
	^ self codePolicy outcomeFor: self agentImageCode
]

{ #category : 'code policy' }
GtLWorkSessionRequest >> codePolicyProblemsOf: aSpec [
	"An unresolved code policy is a problem of the spec's strategies already."

	aSpec codePolicy isResolved ifFalse: [ ^ #() ].
	^ aSpec codePolicy problemsWith: self agentImageCode
]

{ #category : 'code policy' }
GtLWorkSessionRequest >> codePolicySummaryText [
	^ self codePolicy isResolved
		ifTrue: [ self codePolicy summaryText ]
		ifFalse: [ self codePolicy label ]
]

{ #category : 'codex settings' }
GtLWorkSessionRequest >> codexAgentKind [
	"The agent kind when it is Codex, else nil."

	^ draftSpec agentKind ifNotNil: [ :aKind | aKind codexAgentKind ]
]

{ #category : 'codex settings' }
GtLWorkSessionRequest >> codexApprovalPolicy: aString [
	"One of GtLCodexSettings class>>#approvalPolicyChoices; never makes Codex act without asking."

	^ self
		edit: 'codexApprovalPolicy:'
		of: #codexApprovalPolicy
		do: [ self
				editCodex: [ :aKind | aKind settings approvalPolicy: aString ]
				value: aString
				among: GtLCodexSettings approvalPolicyChoices
				named: 'approval policy' ]
]

{ #category : 'codex settings' }
GtLWorkSessionRequest >> codexHome: aPathOrNil [
	"The CODEX_HOME of the sign-in type, nil for the default ~/.codex of the agent home."

	^ self
		edit: 'codexHome:'
		of: #codexHome
		do: [ self
				editCodex: [ :aKind | 
					aKind setup codexHome: aPathOrNil.
					aKind setup completeIn: workbench ] ]
]

{ #category : 'codex settings' }
GtLWorkSessionRequest >> codexMemories: aString [
	"One of GtLCodexSettings class>>#memoriesChoices: codexHome (the Codex home's own setting), on or off."

	^ self
		edit: 'codexMemories:'
		of: #codexMemories
		do: [ self
				editCodex: [ :aKind | aKind settings memories: aString ]
				value: aString
				among: GtLCodexSettings memoriesChoices
				named: 'memories' ]
]

{ #category : 'codex settings' }
GtLWorkSessionRequest >> codexModel: aStringOrNil [
	"Any model name Codex knows, nil for Codex's default."

	^ self
		edit: 'codexModel:'
		of: #codexModel
		do: [ self editCodex: [ :aKind | aKind settings model: aStringOrNil ] ]
]

{ #category : 'codex settings' }
GtLWorkSessionRequest >> codexReasoningEffort: aStringOrNil [
	"One of GtLCodexSettings class>>#reasoningEffortChoices, nil for the model's default."

	^ self
		edit: 'codexReasoningEffort:'
		of: #codexReasoningEffort
		do: [ aStringOrNil
				ifNil: [ self editCodex: [ :aKind | aKind settings reasoningEffort: nil ] ]
				ifNotNil: [ self
						editCodex: [ :aKind | aKind settings reasoningEffort: aStringOrNil ]
						value: aStringOrNil
						among: GtLCodexSettings reasoningEffortChoices
						named: 'reasoning effort' ] ]
]

{ #category : 'codex settings' }
GtLWorkSessionRequest >> codexRefusalOr: aBlock [
	"aBlock gets the Codex agent kind and answers why it refuses, or nil."

	^ self codexAgentKind
		ifNil: [ 'the agent of this request is not Codex: it has no Codex settings' ]
		ifNotNil: [ :aKind | aBlock value: aKind ]
]

{ #category : 'codex settings' }
GtLWorkSessionRequest >> codexSandbox: aString [
	"One of GtLCodexSettings class>>#sandboxChoices."

	^ self
		edit: 'codexSandbox:'
		of: #codexSandbox
		do: [ self
				editCodex: [ :aKind | aKind settings sandbox: aString ]
				value: aString
				among: GtLCodexSettings sandboxChoices
				named: 'sandbox' ]
]

{ #category : 'codex settings' }
GtLWorkSessionRequest >> codexWebSearch: aBoolean [
	^ self
		edit: 'codexWebSearch:'
		of: #codexWebSearch
		do: [ self editCodex: [ :aKind | aKind settings webSearch: aBoolean = true ] ]
]

{ #category : 'accessing - agent folder' }
GtLWorkSessionRequest >> configurationDifferenceTextOf: anAgentFolder for: aSpec [
	"Who configured anAgentFolder and in what aSpec's folder configuration differs from theirs (GtLAgentFolder>>#configurationDifferencesFrom:)."

	^ (self configurationOwnerTextOf: anAgentFolder)
		, ((anAgentFolder configurationDifferencesFrom: aSpec)
				ifEmpty: [ ' with another folder configuration' ]
				ifNotEmpty: [ :theParts | 
					', whose folder configuration differs in '
						, (self andJoin: (theParts collect: [ :each | 'the ' , each ])) ])
]

{ #category : 'accessing - agent folder' }
GtLWorkSessionRequest >> configurationOwnerTextOf: anAgentFolder [
	"The work session that configured anAgentFolder, as people know it."

	| aName |
	aName := anAgentFolder configurationOwnerName
			ifNil: [ ^ 'an earlier work session' ].
	^ (workbench workSessions detect: [ :each | each name = aName ] ifNone: [ nil ])
		ifNil: [ 'the work session ' , aName ]
		ifNotNil: [ :aWorkSession | aWorkSession titleAndName ]
]

{ #category : 'agent folder' }
GtLWorkSessionRequest >> configurationParts [
	"What Create writes into the agent folder besides the agent kind's own files: the instructions, the skills and other parts (GtLAgentConfigurationPart), a client's included."

	^ draftSpec configurationParts asArray
]

{ #category : 'conversation' }
GtLWorkSessionRequest >> continuableConversations [
	"The conversations the request's agent kind can continue, or nil when it continues none."

	^ draftSpec agentKind
		ifNotNil: [ :aKind | aKind continuableConversationsFor: self ]
]

{ #category : 'conversation' }
GtLWorkSessionRequest >> continueAConversation [
	conversationChoice := #continue
]

{ #category : 'conversation' }
GtLWorkSessionRequest >> continueConversation: aConversationToContinue [
	"Create brings it into the new agent folder and continues it."

	conversationChoice := #continue.
	conversationToContinue := aConversationToContinue.
	self adoptConversationTitle: aConversationToContinue title
]

{ #category : 'conversation' }
GtLWorkSessionRequest >> continueConversationWithId: aString [
	| anId |
	anId := (aString ifNil: [ '' ]) trimBoth.
	anId isEmpty
		ifTrue: [ conversationChoice := #continue.
			^ self forgetConversationToContinue ].
	self continuableConversations
		ifNil: [ conversationChoice := #continue.
			^ self forgetConversationToContinue ]
		ifNotNil: [ :theConversations | self continueConversation: (theConversations conversationWithId: anId) ]
]

{ #category : 'conversation' }
GtLWorkSessionRequest >> conversationChoice [
	"#new, or #continue a conversation of an agent's own store (conversationToContinue)."

	^ conversationChoice ifNil: [ #new ]
]

{ #category : 'validating' }
GtLWorkSessionRequest >> conversationProblems [
	self isContinuingAConversation ifFalse: [ ^ #() ].
	conversationToContinue ifNotNil: [ ^ conversationToContinue problemsFor: self ].
	draftSpec agentKind ifNil: [ ^ #('continuing a conversation needs an agent') ].
	self continuableConversations
		ifNil: [ ^ {draftSpec agentKind label , ' cannot continue a conversation'} ].
	^ #('choose the conversation to continue, or paste its id')
]

{ #category : 'conversation' }
GtLWorkSessionRequest >> conversationToContinue [
	^ conversationToContinue
]

{ #category : 'specs' }
GtLWorkSessionRequest >> copyOf: aStrategy [
	^ aStrategy specCopy
]

{ #category : 'instructions' }
GtLWorkSessionRequest >> createInstructionsPage [
	"Creates the missing page from the text, so the user edits the instructions in Lepiter from then on."

	| aPage |
	aPage := self instructionsPage.
	(aPage isNil or: [ aPage exists ]) ifTrue: [ ^ aPage ].
	aPage createWithText: self instructions.
	^ aPage

]

{ #category : 'accessing' }
GtLWorkSessionRequest >> createPlan [
	"The Create of this request as an object to inspect, with the operation Run will submit."

	^ GtLWorkSessionCreatePlan request: self
]

{ #category : 'private' }
GtLWorkSessionRequest >> disable: anMcpServer [
	| aKey |
	aKey := anMcpServer key.
	anMcpServer isServedByTheAgentImage
		ifTrue: [ (draftSpec disabledMcpServices includes: aKey)
				ifFalse: [ draftSpec agent
						disabledMcpServices: (draftSpec disabledMcpServices copyWith: aKey) ].
			^ self ].
	draftSpec agent
		mcpServers: (draftSpec mcpServers
				reject: [ :each | each isResolved and: [ each key = aKey ] ])
]

{ #category : 'mcp servers' }
GtLWorkSessionRequest >> disableMcpServer: aKey [
	^ self
		edit: 'disableMcpServer: ' , aKey asString
		of: #mcpServer
		about: (self mcpServerKeyOrNil: aKey)
		do: [ self
				availableMcpServerAt: aKey
				refusalOr: [ :aServer | self disable: aServer ] ]
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> draftSpec [
	"The spec I edit, which spec copies for a new work session."

	^ draftSpec
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest >> edit: anEdit of: aPart about: aSubjectOrNil do: aBlock [
	"Every edit that can be refused: aBlock answers why, or nil when it is done. A refusal changed nothing; it stays one of my problems (validate, so Create refuses), with the label of aPart as its source, until an edit of that part is done (forgetRefusalsOf:about:), the part is replaced or another profile is chosen; lastRefusal answers it at once. aSubjectOrNil is the service, MCP server or configuration part the edit names when it exists. A done edit fits the Default shared agent folder again (fitTheDefaultAgentFolder). Answers me, so edits cascade."

	| aReason |
	aReason := aBlock value.
	aReason
		ifNil: [ self forgetRefusalsOf: aPart about: aSubjectOrNil.
			lastRefusal := nil.
			self fitTheDefaultAgentFolder ]
		ifNotNil: [ lastRefusal := GtLRequestProblem
					source: (self class labelOfPart: aPart)
					text: aReason
					edit: anEdit.
			self refusals at: aPart -> aSubjectOrNil put: lastRefusal ]
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest >> edit: anEdit of: aPart do: aBlock [
	^ self
		edit: anEdit
		of: aPart
		about: nil
		do: aBlock
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> editBedrock: aBlock [
	"aBlock gets the Bedrock setup to edit; answers nil, or why there is none."

	^ self
		bedrockRefusalOr: [ :aSetup | 
			aBlock value: aSetup.
			nil ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> editClaude: aBlock [
	"aBlock gets the Claude agent kind to edit; answers nil, or why there is none."

	^ self
		claudeRefusalOr: [ :aKind | 
			aBlock value: aKind.
			nil ]
]

{ #category : 'codex settings' }
GtLWorkSessionRequest >> editCodex: aBlock [
	"aBlock gets the Codex agent kind to edit; answers nil, or why there is none."

	^ self
		codexRefusalOr: [ :aKind | 
			aBlock value: aKind.
			nil ]
]

{ #category : 'private' }
GtLWorkSessionRequest >> editCodex: aBlock value: aValue among: theChoices named: aName [
	"A Codex setting with a fixed set of values: aBlock sets aValue when it is one of theChoices."

	^ self
		codexRefusalOr: [ :aKind | 
			(theChoices includes: aValue)
				ifTrue: [ aBlock value: aKind.
					nil ]
				ifFalse: [ 'no Codex ' , aName , ' is ' , aValue printString
						, ': choose one of ' , (', ' join: theChoices) ] ]
]

{ #category : 'private' }
GtLWorkSessionRequest >> enable: anMcpServer [
	anMcpServer isServedByTheAgentImage
		ifTrue: [ ^ draftSpec agent
				disabledMcpServices: (draftSpec disabledMcpServices copyWithout: anMcpServer key) ].
	(anMcpServer isEnabledIn: draftSpec) ifTrue: [ ^ self ].
	draftSpec agent
		mcpServers: (draftSpec mcpServers copyWith: (self copyOf: anMcpServer))
]

{ #category : 'mcp servers' }
GtLWorkSessionRequest >> enableMcpServer: aKey [
	"An image server is offered to the agents again; any other server is copied into the spec, a known one from its default."

	^ self
		edit: 'enableMcpServer: ' , aKey asString
		of: #mcpServer
		about: (self mcpServerKeyOrNil: aKey)
		do: [ self
				availableMcpServerAt: aKey
				refusalOr: [ :aServer | self enable: aServer ] ]
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> existingAgentFolder [
	"The agent folder the request names when it exists already, else nil."

	^ self existingAgentFolderOf: draftSpec
]

{ #category : 'private' }
GtLWorkSessionRequest >> existingAgentFolderOf: aSpec [
	"The agent folder aSpec names when it exists already, else nil."

	aSpec agentFolderPolicy ifNil: [ ^ nil ].
	^ (aSpec agentFolderPolicy existingFolderIn: workbench layout)
		ifNotNil: [ :aDirectory | GtLAgentFolder directory: aDirectory ]
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> explicitPortForService: aName [
	^ explicitPorts at: aName ifAbsent: [ nil ]
]

{ #category : 'private' }
GtLWorkSessionRequest >> fileAtTypedPath: aPath [
	"A path as a person types it: ~ is the HOME of my agent, a relative path is inside the root."

	^ GtLClaudeFolder
		fileAtTypedPath: aPath
		home: self agentHome
		ifNotInHome: [ workbench layout fileAt: aPath ]
]

{ #category : 'private - agent' }
GtLWorkSessionRequest >> firstOfferedAgentKind [
	^ (workbench formChoiceClassesUnder: GtLAgentKind) first new
]

{ #category : 'accessing - agent folder' }
GtLWorkSessionRequest >> fitTheDefaultAgentFolder [
	"While the setting Default shared agent folder decides my agent folder (usesTheDefaultAgentFolder), the folder is that one when it takes my folder configuration: nobody configured it yet, or a work session with my folder configuration did. Otherwise it is a new folder of my own, and a note says why, so that another agent, other instructions or another sign-in is no refusal. Sent when I am made from a profile and after each edit of my folder configuration (edit:of:about:do:, setInstructionsPart:, skillSources:, setAgentKind:), never when I am read. A plan made before such an edit is stale (GtLWorkSessionCreatePlan>>#isStale: its digest holds the spec, and so the folder), so its Run is refused and never makes another folder than it showed; a change of the folder itself, such as another work session configuring it, with no edit is a refusal (validate)."

	self usesTheDefaultAgentFolder ifFalse: [ ^ self ].
	self fitTheDefaultAgentFolderAs: workbench defaultSharedAgentFolderPolicy
]

{ #category : 'accessing - agent folder' }
GtLWorkSessionRequest >> fitTheDefaultAgentFolderAs: aDefaultOrNil [
	| aFolder aSpec |
	defaultAgentFolderNote := nil.
	aDefaultOrNil ifNil: [ ^ self ].
	draftSpec agentKind ifNil: [ ^ self ].
	draftSpec agent folderPolicy: aDefaultOrNil.
	aFolder := (aDefaultOrNil existingFolderIn: workbench layout)
			ifNil: [ ^ self ]
			ifNotNil: [ :aDirectory | GtLAgentFolder directory: aDirectory ].
	aFolder manifestProblem ifNotNil: [ ^ self ].
	aSpec := self spec.
	(aFolder isConfiguredLike: aSpec) ifTrue: [ ^ self ].
	draftSpec agent folderPolicy: GtLNewAgentFolderPolicy new.
	defaultAgentFolderNote := 'a new agent folder of its own: the Default shared agent folder '
			, aFolder directory fullName , ' was configured by '
			, (self configurationDifferenceTextOf: aFolder for: aSpec)
			, '; choose Shared folder or Existing folder to share a folder'
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> folderName [
	^ folderName
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> folderName: aStringOrNil [
	"Empty: the profile's naming policy names the folder."

	folderName := (aStringOrNil ifNil: [ '' ]) trimBoth ifEmpty: [ nil ]
]

{ #category : 'folders' }
GtLWorkSessionRequest >> folderNameFormOf: aName [
	"The agent kind's form (GtLAgentKind>>folderNameFormOf:); a request without an agent folds case only."

	^ draftSpec agentKind
		ifNil: [ aName asLowercase ]
		ifNotNil: [ :aKind | aKind folderNameFormOf: aName ]
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> folderTitle [
	"The title a client naming policy may use: the user's title, else the first line of the prompt. Only the user's title is persisted as the title."

	^ title ifNil: [ self class titleFromPrompt: (prompt ifNil: [ '' ]) ]
]

{ #category : 'conversation' }
GtLWorkSessionRequest >> forgetConversationToContinue [
	"Clear in the form: the choice stays, and validation asks for a conversation."

	conversationToContinue := nil.
	self adoptConversationTitle: ''
]

{ #category : 'validating' }
GtLWorkSessionRequest >> forgetRefusals [
	"The refused edits are no longer my problems; what they refused stays as it was."

	refusals := nil.
	lastRefusal := nil
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest >> forgetRefusalsOf: aPart about: aSubjectOrNil [
	"An edit of aPart that is done clears the refusals about the same subject and the ones that named none that exists (a typo), and the refusals of the parts it replaces (partsReplacedBy:)."

	self refusals removeKey: aPart -> aSubjectOrNil ifAbsent: [ nil ].
	self refusals removeKey: aPart -> nil ifAbsent: [ nil ].
	self forgetRefusalsOfParts: (self class partsReplacedBy: aPart)
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest >> forgetRefusalsOfParts: theParts [
	(self refusals keys select: [ :each | theParts includes: each key ])
		do: [ :each | self refusals removeKey: each ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionRequest >> gtFormFor: aView [
	<gtView>
	^ aView explicit
		title: 'Form';
		priority: 1;
		question: 'What should the new work session be? Edit the request, read the problems and the preview, then create it.';
		stencil: [ BrScrollPane new
				aptitude: BrScrollPaneAptitude + BrGlamorousWithVerticalScrollbarAptitude;
				matchParent;
				content: (GtLWorkSessionRequestElement new request: self) ]
]

{ #category : 'actions' }
GtLWorkSessionRequest >> gtInspectCreatePlanActionFor: anAction [
	<gtAction>
	^ anAction button
		icon: BrGlamorousVectorIcons inspect;
		label: 'Inspect plan';
		tooltip: 'Open the Create this request would run, with its steps; Run there creates the work session';
		id: #'request-inspect-create-plan';
		priority: 20;
		action: [ :aButton | aButton phlow spawnObject: self createPlan ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionRequest >> gtPreviewFor: aView [
	<gtView>
	^ aView forward
		title: 'Preview';
		priority: 30;
		question: 'Which steps will create: run for this request, which only check, and from which one is a work session left behind?';
		object: [ self preview ];
		view: #gtPlanFor:
]

{ #category : 'gt-extensions' }
GtLWorkSessionRequest >> gtProblemsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Problems';
		priority: 20;
		question: 'What would make create: refuse this request?';
		items: [ self validate ];
		column: 'Source'
			text: [ :each | each source ]
			width: 180;
		column: 'Problem' text: [ :each | each text ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionRequest >> gtSpecFor: aView [
	<gtView>
	^ aView forward
		title: 'Spec';
		priority: 40;
		question: 'Which resolved spec will the new work session persist?';
		object: [ self spec ];
		view: #gtJsonFor:
]

{ #category : 'settings' }
GtLWorkSessionRequest >> hasAgent [
	^ draftSpec agentKind notNil
]

{ #category : 'settings' }
GtLWorkSessionRequest >> imageSource: anImageSource [
	draftSpec image source: anImageSource
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> importBedrockSettingsFrom: aPathString [
	"An action of the Bedrock section, not an edit: the Bedrock settings of a folder Claude Code already runs through Bedrock in (~ stands for the agent home) become the workbench's, and this request's Bedrock values; its Claude folder stays. Answers why it is refused, or nil."

	| aPath |
	aPath := aPathString trimBoth.
	aPath ifEmpty: [ ^ 'give the folder to import the Bedrock settings from' ].
	^ self
		bedrockRefusalOr: [ :aSetup | 
			(workbench importBedrockSettingsFrom: (self fileAtTypedPath: aPath))
				ifNil: [ self setClaudeSetupForgettingItsRefusals: (self newBedrockSetupLike: aSetup) ] ]
]

{ #category : 'agent environment' }
GtLWorkSessionRequest >> inheritAgentEnvironmentVariable: aName [
	"The agent gets the workbench image's value of aName at each launch; the value is never written."

	^ self
		edit: 'inheritAgentEnvironmentVariable: ' , aName asString
		of: #agentEnvironment
		do: [ (self refusalOfAgentEnvironmentVariable: aName)
				ifNil: [ draftSpec agentEnvironment inherit: aName.
					nil ] ]
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> initialWorlds [
	^ draftSpec initialWorlds
]

{ #category : 'settings' }
GtLWorkSessionRequest >> initialWorlds: aSymbol [
	draftSpec image initialWorlds: aSymbol
]

{ #category : 'settings' }
GtLWorkSessionRequest >> instructions [
	^ self instructionsPart ifNil: [ '' ] ifNotNil: [ :aPart | aPart text ifNil: [ '' ] ]

]

{ #category : 'settings' }
GtLWorkSessionRequest >> instructions: aString [
	"The text of the instructions, kept with their page: the fallback while the page does not exist, and the text the page is created from."

	self
		setInstructionsPart: (GtLInstructionsPart pageTitled: self instructionsPageTitle text: aString)

]

{ #category : 'instructions' }
GtLWorkSessionRequest >> instructionsFileText [
	"What the agent folder's instructions file will hold, as Create writes it."

	^ ((self instructionsPart ifNil: [ ^ '' ]) resolvedIn: workbench lepiterDatabase) fileText

]

{ #category : 'instructions' }
GtLWorkSessionRequest >> instructionsPage [
	^ self instructionsPart ifNotNil: [ :aPart | aPart pageIn: workbench lepiterDatabase ]

]

{ #category : 'instructions' }
GtLWorkSessionRequest >> instructionsPageTitle [
	^ self instructionsPart ifNotNil: [ :aPart | aPart pageTitle ]

]

{ #category : 'instructions' }
GtLWorkSessionRequest >> instructionsPart [
	^ draftSpec configurationParts
		detect: [ :each | each isInstructions ]
		ifNone: [ nil ]

]

{ #category : 'mcp servers' }
GtLWorkSessionRequest >> isAddedMcpServer: aConfiguration [
	^ self addedMcpServers anySatisfy: [ :each | each key = aConfiguration key ]
]

{ #category : 'conversation' }
GtLWorkSessionRequest >> isContinuingAConversation [
	^ self conversationChoice = #continue
]

{ #category : 'code policy' }
GtLWorkSessionRequest >> isDefaultCodePolicy [
	"Whether the code policy is the one the image source gives by default."

	^ self codePolicy class
		== (draftSpec imageSource defaultCodePolicyIn: workbench) class
]

{ #category : 'conversation' }
GtLWorkSessionRequest >> keepsOriginalTranscript [
	^ keepsOriginalTranscript = true
]

{ #category : 'conversation' }
GtLWorkSessionRequest >> keepsOriginalTranscript: aBoolean [
	"Through ACP, Create renames the other transcripts of the continued conversation unless this is true (setsAsideOtherTranscripts)."

	keepsOriginalTranscript := aBoolean
]

{ #category : 'private - agent' }
GtLWorkSessionRequest >> kindToChoose: anAgentKindClass [
	"The agent kind of anAgentKindClass this request had before it changed to another agent, with its own edits, else a new one with the defaults: switching back and forth keeps each agent's settings until another profile or No agent."

	^ (kindsSetAside
		ifNotNil: [ :theKinds | theKinds at: anAgentKindClass ifAbsent: [ nil ] ])
		ifNil: [ anAgentKindClass new ]
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> labelOfChoice: aKey of: aRole [
	^ (self offeredChoicesOf: aRole)
		detect: [ :each | each key = aKey ]
		ifFound: [ :each | each value ]
		ifNone: [ aKey asString ]
]

{ #category : 'validating' }
GtLWorkSessionRequest >> lastRefusal [
	"The refusal of the latest edit that can be refused, a GtLRequestProblem whose source is the label of the part and whose edit is the edit, or nil when that edit was done: for a script that checks an edit at once."

	^ lastRefusal
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> leaveClaudeSettingToAgentFolder: anId [
	"anId is permissionMode or language (GtLClaudeCodeSettings class>>#agentFolderKeys)."

	| theKeys |
	theKeys := GtLClaudeCodeSettings agentFolderKeys keys.
	^ self
		edit: 'leaveClaudeSettingToAgentFolder: ' , anId asString
		of: #leaveToAgentFolder
		do: [ (theKeys includes: anId asString)
				ifTrue: [ self editClaude: [ :aKind | aKind settings leaveToAgentFolder: anId asString ] ]
				ifFalse: [ 'no Claude setting named ' , anId printString
						, ' can be left to the agent folder: ' , (', ' join: theKeys) ] ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> loadTheWorkbenchBedrockSettings [
	"An action of the Bedrock section, not an edit: the form's Bedrock values become the workbench's again (with the AWS configuration's for what it leaves empty); the Claude folder and the settings file stay. Answers why it is refused, or nil."

	^ self
		bedrockRefusalOr: [ :aSetup | self setClaudeSetupForgettingItsRefusals: (self newBedrockSetupLike: aSetup) ]
]

{ #category : 'mcp servers' }
GtLWorkSessionRequest >> mcpDelivery [
	"How the agent gets its MCP servers (GtLMcpDelivery, the agent kind's), nil without an agent."

	^ draftSpec agentKind ifNotNil: [ :aKind | aKind mcpDelivery ]
]

{ #category : 'mcp servers' }
GtLWorkSessionRequest >> mcpDeliveryLabel [
	"How the agent gets its MCP servers, as the form names it for the request's run mode; nil without an agent."

	^ self mcpDelivery
		ifNotNil: [ :aDelivery | draftSpec runModeOrNoAgent mcpDeliveryLabelOf: aDelivery ]
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest >> mcpServerKeyOrNil: aKey [
	^ (self availableMcpServers anySatisfy: [ :each | each key = aKey ])
		ifTrue: [ aKey ]
		ifFalse: [ nil ]
]

{ #category : 'mcp servers' }
GtLWorkSessionRequest >> mcpServers [
	"The servers the agents of the new work session get."

	^ GtLMcpServerConfiguration enabledFor: draftSpec
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> mcpServices [
	^ draftSpec services select: [ :each | each isMcp ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> memoryFoldersText [
	"The form's note under a shared memory: the memory folders the workbench knows and who uses each."

	| theFolders |
	theFolders := workbench memoryFolders.
	theFolders
		ifEmpty: [ ^ 'no memory folder yet: a name makes <root>/memories/<name> at the first launch' ].
	^ 'memory folders: '
		, ('; '
				join: (theFolders collect: [ :each | each name , ' (' , each usersText , ')' ]))
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> namingPolicy [
	"A folder name the user gave wins over the profile's naming policy."

	^ folderName
		ifNil: [ profile namingPolicy ]
		ifNotNil: [ :aName | GtLExplicitNamingPolicy folderName: aName ]
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest >> newBedrockSetupLike: aBedrockSetup [
	"The workbench's Bedrock values, with the Claude folder and the settings file of aBedrockSetup."

	^ GtLBedrockClaudeSetup new
		claudeFolder: aBedrockSetup claudeFolder;
		settingsFile: aBedrockSetup settingsFile;
		yourself
]

{ #category : 'validating' }
GtLWorkSessionRequest >> notes [
	"What the form tells without refusing Create, such as a GT release that is not the latest because the latest is not known, a model not known to offer ultracode, a Claude folder without a login yet, why the Default shared agent folder was not taken, what an existing agent folder keeps of its own, a Claude folder other than that of the work sessions sharing the agent folder, how a run mode without a window at start answers its permission prompts, where a continued conversation is copied from, or a configuration part's page that is not found."

	| aFolder theImageNotes |
	theImageNotes := (draftSpec imageSource notesFor: self)
			, (defaultAgentFolderNote ifNil: [ #() ] ifNotNil: [ :aNote | {aNote} ]).
	draftSpec agentKind ifNil: [ ^ theImageNotes ].
	aFolder := self existingAgentFolderOf: draftSpec.
	^ theImageNotes , (draftSpec agentKind notesIn: workbench folder: aFolder)
		, self claudeFolderNotes , self sharedAgentFolderNotes
		, (aFolder
				ifNil: [ #() ]
				ifNotNil: [ [ aFolder claudeSettings
						keptValueNotesFor: (draftSpec agentKind settingsFileEntriesFor: draftSpec) ]
						on: Error
						do: [ :anError | #() ] ]) , (draftSpec runModeOrNoAgent notesFor: self)
		, self preferredRunModeNotes
		, (conversationToContinue
				ifNil: [ #() ]
				ifNotNil: [ :aConversation | aConversation notesFor: self ])
		, (draftSpec configurationParts flatCollect: [ :each | each notesFor: self ])
				asArray
]

{ #category : 'choices' }
GtLWorkSessionRequest >> offeredChoices [
	^ OrderedDictionary new
		at: #agentKind
			put: [ (workbench formChoicesUnder: GtLAgentKind)
					, {GtLNoAgentRunMode new formChoice -> GtLNoAgentRunMode formLabel} ];
		at: #runMode put: [ workbench formChoicesUnder: GtLAgentRunMode ];
		at: #imageSource put: [ workbench formChoicesUnder: GtLImageSource ];
		at: #window put: [ GtLWindowChoice formChoices ];
		at: #claudeSetup
			put: [ self
					choicesOfClaude: [ workbench offeredSetupTypeChoicesOf: GtLClaudeCodeAgentKind ] ];
		at: #mcpDelivery
			put: [ draftSpec agentKind
					ifNil: [ #() ]
					ifNotNil: [ :aKind | aKind offeredMcpDeliveryChoicesFor: draftSpec runModeOrNoAgent in: workbench ] ];
		at: #codePolicy put: [ workbench formChoicesUnder: GtLCodePolicy ];
		at: #permissionMode
			put: [ self
					choicesOfClaude: [ GtLClaudePermissionMode all collect: [ :each | each key -> each label ] ] ];
		at: #codexSetup
			put: [ self
					choicesOfCodex: [ workbench offeredSetupTypeChoicesOf: GtLCodexAgentKind ] ];
		at: #codexReasoningEffort
			put: [ self
					choicesOfCodex: [ self choicesFrom: GtLCodexSettings reasoningEffortChoices ] ];
		at: #codexApprovalPolicy
			put: [ self
					choicesOfCodex: [ self choicesFrom: GtLCodexSettings approvalPolicyChoices ] ];
		at: #codexSandbox
			put: [ self choicesOfCodex: [ self choicesFrom: GtLCodexSettings sandboxChoices ] ];
		yourself
]

{ #category : 'choices' }
GtLWorkSessionRequest >> offeredChoicesOf: aRole [
	"What the choice edit of aRole takes now (none of the choices of Claude Code or of Codex for a request without that agent), as key -> label in the order the New session form shows them, so a client's UI lists them instead of hard-coding them: #agentKind (useAgentKindChoice:), #runMode (useRunModeChoice:), #imageSource (useImageChoice:text:), #window (useWindowChoice:), #claudeSetup (useClaudeSetupChoice:), #mcpDelivery (useMcpDeliveryChoice:), #codePolicy (useCodePolicyChoice:), #permissionMode (usePermissionModeChoice:), #codexSetup (useCodexSetupChoice:), #codexReasoningEffort (codexReasoningEffort:), #codexApprovalPolicy (codexApprovalPolicy:) and #codexSandbox (codexSandbox:)."

	^ (self offeredChoices
		at: aRole
		ifAbsent: [ ^ self
				error: 'no choice role ' , aRole printString , ': one of '
						, (', ' join: (self offeredChoices keys collect: [ :each | each printString ])) ])
		value
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> planDigest [
	"What a Create plan is built from: a plan whose request answers another digest now is stale."

	^ GtLCanonicalJson
		lineOf: (OrderedDictionary new
				at: 'spec' put: self spec asDictionary;
				at: 'title' put: title;
				at: 'prompt' put: prompt;
				at: 'folderName' put: folderName;
				at: 'conversation'
					put: (conversationToContinue
							ifNotNil: [ :aConversation | aConversation asSpecDictionary ]);
				at: 'keepsOriginalTranscript' put: self keepsOriginalTranscript;
				yourself)
]

{ #category : 'overrides' }
GtLWorkSessionRequest >> port: aPort forService: aName [
	"A port of my own for the service named aName instead of one allocated at Create (allocatePortForService:)."

	^ self
		edit: 'port:forService: ' , aName asString
		of: #port
		about: (self serviceNameOrNil: aName)
		do: [ self refusalOfPort: aPort forService: aName ]
]

{ #category : 'validation' }
GtLWorkSessionRequest >> preferredRunModeNotes [
	"The form says when the agent does not run in the workbench's Preferred run mode because it cannot."

	| aPreferred |
	draftSpec agentKind ifNil: [ ^ #() ].
	aPreferred := (GtLAgentRunMode
			formChoiceClassAt: workbench settings preferredRunMode) new.
	self runModeChoice = aPreferred formChoice ifTrue: [ ^ #() ].
	^ (aPreferred refusalToRun: draftSpec agentKind)
		ifNil: [ #() ]
		ifNotNil: [ :aReason | 
			{'the agent runs ' , draftSpec runMode runsInPhrase , ', not '
					, aPreferred runsInPhrase
					, ' as the workbench''s Preferred run mode (Settings) says: ' , aReason} ]
]

{ #category : 'creating' }
GtLWorkSessionRequest >> preview [
	"The operation that create: would run, not submitted, with its steps built: the preview shows the real steps, not a parallel text. Its work session is named now (sessionNameNoting:), so its id, its target and every line of its Create name it from the first; a name that cannot be given refuses the plan, with the request's problems when it has some."

	| aWorkSession aNameProblem anOperation |
	aWorkSession := GtLWorkSession
			newIn: workbench
			spec: self spec
			title: title.
	aWorkSession
		setName: (self sessionNameNoting: [ :aProblem | aNameProblem := aProblem ])
		created: nil.
	anOperation := aWorkSession newOperation: #create with: self.
	aNameProblem
		ifNotNil: [ ^ anOperation
				endRefused: (self validate
							ifEmpty: [ aNameProblem ]
							ifNotEmpty: [ :theProblems | '; ' join: (theProblems collect: [ :each | each text ]) ])
					by: (anOperation
							admissionRuleNamed: GtLOperationAdmission planRefusalRuleName)
					journaled: false;
				yourself ].
	[ anOperation buildSteps ]
		on: Error
		do: [ :anError | 
			anOperation
				endRefused: 'the steps cannot be built: ' , anError messageText
				by: (anOperation
						admissionRuleNamed: GtLOperationAdmission planRefusalRuleName)
				journaled: false ].
	^ anOperation
]

{ #category : 'printing' }
GtLWorkSessionRequest >> printOn: aStream [
	aStream
		nextPutAll: 'Request ';
		print: title;
		nextPutAll: ' with ';
		nextPutAll: profile name.
	self changesFromProfile
		ifNotEmpty: [ :theChanges | 
			aStream
				nextPutAll: ' (changed: ';
				nextPutAll: (', ' join: theChanges);
				nextPut: $) ]
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> profile [
	^ profile
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> profile: aProfile [
	"The settings start again from the profile's template, whose agent runs where the workbench runs a new agent of its kind (GtLWorkbenchProfile>>#specIn:): what was edited, and refused, before is forgotten. The Default shared agent folder is fitted now (fitTheDefaultAgentFolder)."

	profile := aProfile.
	draftSpec := aProfile specIn: workbench.
	usesTheDefaultAgentFolder := aProfile takesTheDefaultAgentFolderIn: workbench.
	defaultAgentFolderNote := nil.
	explicitPorts := OrderedDictionary new.
	addedMcpServers := OrderedCollection new.
	agentPartsSetAside := nil.
	kindsSetAside := nil.
	self forgetRefusals.
	self fitTheDefaultAgentFolder
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> profileChangesText [
	"Empty while I name what my profile names; else 'Starting point · changed: Codex · choose it again to start from it', as the profile list says it (GtLWorkSessionRequestElement>>#chooseProfile:)."

	| theChanges |
	theChanges := self changesFromProfile.
	theChanges ifEmpty: [ ^ '' ].
	^ 'Starting point · changed: ' , (', ' join: theChanges)
		, ' · choose it again to start from it'
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> prompt [
	^ prompt
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> prompt: aString [
	prompt := aString
]

{ #category : 'mcp servers' }
GtLWorkSessionRequest >> reasonNotToAddMcpServer: aConfiguration [
	"Why addMcpServerConfiguration: would refuse aConfiguration, or nil: for a UI that shows it before adding."

	aConfiguration isServedByTheAgentImage
		ifTrue: [ ^ 'the MCP servers of the agent image come from its MCP services: enable or disable a service instead' ].
	(self availableMcpServers anySatisfy: [ :each | each key = aConfiguration key ])
		ifTrue: [ ^ 'there is already an MCP server named ' , aConfiguration key ].
	^ nil
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest >> refusalOfAgentEnvironmentVariable: aName [
	self hasAgent
		ifFalse: [ ^ 'a request without an agent has no agent environment' ].
	aName isEmptyOrNil ifTrue: [ ^ 'an agent environment variable needs a name' ].
	^ nil
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest >> refusalOfPort: aPort forService: aName [
	(draftSpec serviceNamed: aName)
		ifNil: [ ^ 'no service is named ' , aName printString , ': one of '
				, (', ' join: (draftSpec services collect: [ :each | each name ])) ].
	(aPort isInteger and: [ aPort between: 1 and: 65535 ])
		ifFalse: [ ^ 'a port is a whole number from 1 to 65535, not ' , aPort printString ].
	explicitPorts at: aName put: aPort.
	^ nil
]

{ #category : 'private' }
GtLWorkSessionRequest >> refusalOfSetupTypeChoice: aChoice [
	"nil for a type the workbench offers, or one no class knows (choice:among:under:named:do: says why)."

	| theOffered aClass |
	theOffered := self offeredChoicesOf: #claudeSetup.
	(theOffered anySatisfy: [ :each | each key = aChoice ]) ifTrue: [ ^ nil ].
	aClass := GtLFormChoices
			classUnder: GtLClaudeSetup
			at: aChoice
			ifNone: [ ^ nil ].
	^ 'the ' , GtLClaudeCodeAgentKind setupTypeNoun , ' ' , aClass formLabel , ' ('
		, (GtLFormChoices keyText: aChoice) , ') is ' , GtLAgentKind notOfferedText
		, ' (the setting ' , GtLClaudeCodeAgentKind setupTypesSettingKey
		, '): choose one of '
		, (', ' join: (theOffered collect: [ :each | GtLFormChoices keyText: each key ]))
		, ', or set it from a script with useClaudeSetup:'
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest >> refusalToAddConfigurationPart: anAgentConfigurationPart [
	self hasAgent
		ifFalse: [ ^ 'a request without an agent has no agent folder to configure' ].
	anAgentConfigurationPart isInstructions
		ifTrue: [ ^ 'the instructions are set with useInstructionsText: or useInstructionsPage:' ].
	(draftSpec configurationParts includes: anAgentConfigurationPart)
		ifFalse: [ draftSpec configurationParts add: anAgentConfigurationPart ].
	^ nil
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest >> refusalToUseBedrockModelIds: aDictionaryOrNil [
	aDictionaryOrNil
		ifNotNil: [ (aDictionaryOrNil keys
				reject: [ :each | GtLClaudeSetup modelFamilies includes: each ])
				ifNotEmpty: [ :theUnknown | ^ self unknownFamiliesText: theUnknown ] ].
	^ self editBedrock: [ :aSetup | aSetup modelIds: aDictionaryOrNil ]
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest >> refusalToUseBedrockModelIdsText: aString [
	| theIds |
	theIds := [ GtLBedrockClaudeSetup modelIdsFromText: aString ]
			on: Error
			do: [ :anError | ^ anError messageText ].
	^ self refusalToUseBedrockModelIds: theIds
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest >> refusalToUsePermissionMode: aPermissionModeOrKey [
	^ (GtLClaudePermissionMode all
		detect: [ :each | each = aPermissionModeOrKey or: [ each key = aPermissionModeOrKey ] ]
		ifNone: [ nil ])
		ifNil: [ 'no permission mode is ' , (GtLFormChoices keyText: aPermissionModeOrKey)
				, ': choose one of '
				, (', ' join: (GtLClaudePermissionMode all collect: [ :each | each key ])) ]
		ifNotNil: [ :aMode | self editClaude: [ :aKind | aKind settings permissionMode: aMode ] ]
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest >> refusals [
	"The refused edits that no edit of their part cleared since, by part (edit:of:about:do:)."

	^ refusals ifNil: [ refusals := OrderedDictionary new ]
]

{ #category : 'private - agent' }
GtLWorkSessionRequest >> removeAgent [
	| aBlank |
	self hasAgent ifTrue: [ self setAsideTheAgentParts ].
	kindsSetAside := nil.
	defaultAgentFolderNote := nil.
	aBlank := GtLWorkSessionSpec new.
	draftSpec agent
		kind: nil;
		runMode: GtLNoAgentRunMode new;
		terminalApplication: nil;
		environment: aBlank agentEnvironment;
		folderPolicy: nil;
		configurationParts: OrderedCollection new.
	self startANewConversation.
	^ nil
]

{ #category : 'agent folder' }
GtLWorkSessionRequest >> removeConfigurationPart: anAgentConfigurationPart [
	^ self
		edit: 'removeConfigurationPart: ' , anAgentConfigurationPart label asString
		of: #configurationPart
		about: anAgentConfigurationPart label asString
		do: [ anAgentConfigurationPart isInstructions
				ifTrue: [ 'the instructions are set with useInstructionsText: or useInstructionsPage:' ]
				ifFalse: [ draftSpec agent
						configurationParts: (draftSpec configurationParts
								reject: [ :each | each = anAgentConfigurationPart ]) asOrderedCollection.
					nil ] ]
]

{ #category : 'mcp servers' }
GtLWorkSessionRequest >> removeMcpServerNamed: aKey [
	self addedMcpServers removeAllSuchThat: [ :each | each key = aKey ].
	draftSpec agent
		mcpServers: (draftSpec mcpServers
				reject: [ :each | each isResolved and: [ each key = aKey ] ])
]

{ #category : 'private' }
GtLWorkSessionRequest >> removeService: aServiceSpec [
	"The refusals of its port go with the service."

	| aName |
	aName := aServiceSpec name.
	draftSpec image
		services: (draftSpec services reject: [ :each | each name = aName ]) asOrderedCollection.
	draftSpec image
		startupSteps: (draftSpec startupSteps
				reject: [ :each | each isResolved and: [ each startsService: aName ] ])
				asOrderedCollection.
	draftSpec agent
		disabledMcpServices: (draftSpec disabledMcpServices copyWithout: aName).
	explicitPorts removeKey: aName ifAbsent: [  ].
	self refusals removeKey: #port -> aName ifAbsent: [ nil ]
]

{ #category : 'editing' }
GtLWorkSessionRequest >> removeServiceNamed: aName [
	^ self
		edit: 'removeServiceNamed: ' , aName asString
		of: #service
		about: (self serviceNameOrNil: aName)
		do: [ (draftSpec serviceNamed: aName)
				ifNil: [ 'no service is named ' , aName printString ]
				ifNotNil: [ :aService | 
					self removeService: aService.
					nil ] ]
]

{ #category : 'specs' }
GtLWorkSessionRequest >> resolvedImageSource [
	"My image source as the spec of Create names it: a release with the tag its choice gives now (GtLImageSource>>#resolveIn:)."

	^ (self copyOf: draftSpec imageSource)
		resolveIn: workbench;
		yourself
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> runModeChoice [
	"How the agent runs: a key of offeredChoicesOf: #runMode (#terminal, #acp, a client's run mode), #noAgent, or #detached, which no form offers."

	self hasAgent ifFalse: [ ^ #noAgent ].
	^ draftSpec runMode formChoice
]

{ #category : 'private - agent' }
GtLWorkSessionRequest >> runModeForANewAgent: anAgentKind [
	"The run mode of an agent added to a request without one: the one the agent it had before ran in, when anAgentKind can; else where the workbench runs a new agent of its kind (GtLWorkbenchSettings>>#runModeFor:)."

	agentPartsSetAside
		ifNotNil: [ :aSpec | (aSpec runMode refusalToRun: anAgentKind) isNil ifTrue: [ ^ aSpec runMode ] ].
	^ workbench settings runModeFor: anAgentKind
]

{ #category : 'validation' }
GtLWorkSessionRequest >> runModeOriginText [
	"Where the run mode comes from, beside the form's run modes, when it is the workbench's Preferred run mode; nil for a run mode the request chose otherwise (the profile card then lists the change) and for a request without an agent."

	draftSpec agentKind ifNil: [ ^ nil ].
	^ self runModeChoice = workbench settings preferredRunMode
		ifTrue: [ 'the Preferred run mode (Settings)' ]
		ifFalse: [ nil ]
]

{ #category : 'editing' }
GtLWorkSessionRequest >> runSetupSource: aSource thenPrompt: aTemplate [
	"ASource runs in the agent image when it is ready; its string answer replaces {setup} in aTemplate, and {prompt} is the prompt of the request."

	draftSpec lifecycleHooks
		add: (GtLSetupThenPromptHook setupSource: aSource prompt: aTemplate)
]

{ #category : 'validating' }
GtLWorkSessionRequest >> runningImagesProblems [
	"Running images, starts and creates in flight: the count admission uses."

	| aCount |
	aCount := workbench imageRunningLimit usedCount.
	aCount < workbench settings maxRunningImages ifTrue: [ ^ #() ].
	^ {GtLRequestProblem
			source: 'Resources'
			text: aCount printString , ' images are running or starting; the limit is '
					, workbench settings maxRunningImages printString}
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> saveBedrockValuesAsTheWorkbenchSettings [
	"An action of the Bedrock section, not an edit: the Bedrock values of this request become the workbench's Bedrock settings. Answers why it is refused, or nil."

	^ self bedrockRefusalOr: [ :aSetup | workbench useBedrockSettingsOf: aSetup ]
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest >> serviceNameOrNil: aName [
	^ (draftSpec serviceNamed: aName) ifNotNil: [ aName ]
]

{ #category : 'creating' }
GtLWorkSessionRequest >> sessionNameNoting: aBlock [
	"The name, and so the id, of the work session my Create makes: the name my naming policy gives for my folder title that no session folder and no work session of my workbench has (GtLWorkbench>>#isSessionNameTaken:). The name chosen last is kept while my policy and title are the same and it stays free, so the plan shown and the one Run submits name one work session. A name that cannot be given goes to aBlock, and a name of no folder is answered."

	| aPolicy aKey |
	aPolicy := self namingPolicy.
	aKey := GtLCanonicalJson
			lineOf: {aPolicy asSpecDictionary.
					self folderTitle}.
	(chosenName notNil
		and: [ chosenName key = aKey
				and: [ (workbench isSessionNameTaken: chosenName value) not ] ])
		ifTrue: [ ^ chosenName value ].
	^ [ (chosenName := aKey
			-> (aPolicy
					folderNameFor: self folderTitle
					in: workbench layout
					environment: workbench system
					taken: [ :each | workbench isSessionNameTaken: each ])) value ]
		on: Error
		do: [ :anError | 
			chosenName := nil.
			aBlock value: anError messageText.
			anError return: 'unnamed-' , (UUID new asString36 first: 8) ]
]

{ #category : 'private - agent' }
GtLWorkSessionRequest >> setAgentKind: anAgentKind [
	"Answers why it is refused, or nil. Without an agent, anAgentKind runs where the agent the request had before ran, when it can, else in the Preferred run mode when it can run there, else in the first run mode it can run in (runModeForANewAgent:). The agent it replaces is set aside (kindToChoose:). Another agent fits the Default shared agent folder again (fitTheDefaultAgentFolder)."

	self hasAgent
		ifFalse: [ ^ (self addAgent: anAgentKind runMode: (self runModeForANewAgent: anAgentKind))
				ifNil: [ self fitTheDefaultAgentFolder.
					nil ] ].
	(draftSpec runMode refusalToRun: anAgentKind)
		ifNotNil: [ :aReason | ^ aReason ].
	anAgentKind completeIn: workbench environment: draftSpec agentEnvironment.
	self setAsideTheAgentKind.
	draftSpec agent kind: anAgentKind.
	(conversationToContinue notNil
		and: [ (anAgentKind canContinue: conversationToContinue) not ])
		ifTrue: [ self startANewConversation ].
	self fitTheDefaultAgentFolder.
	^ nil
]

{ #category : 'private - agent' }
GtLWorkSessionRequest >> setAsideTheAgentKind [
	draftSpec agentKind
		ifNotNil: [ :aKind | 
			(kindsSetAside ifNil: [ kindsSetAside := Dictionary new ])
				at: aKind class
				put: aKind ]
]

{ #category : 'private - agent' }
GtLWorkSessionRequest >> setAsideTheAgentParts [
	"What no agent owns, kept while the request has no agent so that an agent chosen again gets it back (addAgent:runMode:)."

	agentPartsSetAside := GtLWorkSessionSpec new.
	agentPartsSetAside agent
		runMode: draftSpec runMode;
		environment: draftSpec agentEnvironment;
		folderPolicy: draftSpec agentFolderPolicy;
		configurationParts: draftSpec configurationParts
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest >> setClaudeSetup: aClaudeSetup [
	"A setup takes what it lacks from the workbench: Bedrock's values, from its Bedrock settings."

	^ self
		editClaude: [ :aKind | 
			aClaudeSetup completeIn: workbench.
			aKind setup: aClaudeSetup ]
]

{ #category : 'private - refusals' }
GtLWorkSessionRequest >> setClaudeSetupForgettingItsRefusals: aClaudeSetup [
	"For the actions of the Bedrock section, which are not edits: the setup they set replaces the parts of the one before, and their refusals."

	^ (self setClaudeSetup: aClaudeSetup)
		ifNil: [ self forgetRefusalsOfParts: self class claudeSetupParts.
			self fitTheDefaultAgentFolder.
			nil ]
]

{ #category : 'private' }
GtLWorkSessionRequest >> setCodexSetup: aCodexSetup [
	^ self
		editCodex: [ :aKind | 
			aCodexSetup completeIn: workbench.
			aKind setup: aCodexSetup ]
]

{ #category : 'private' }
GtLWorkSessionRequest >> setInstructionsPart: anInstructionsPart [
	draftSpec agent
		configurationParts: (draftSpec configurationParts reject: [ :each | each isInstructions ])
				asOrderedCollection.
	anInstructionsPart isEmpty
		ifFalse: [ draftSpec configurationParts addFirst: anInstructionsPart ].
	self fitTheDefaultAgentFolder
]

{ #category : 'private - agent' }
GtLWorkSessionRequest >> setRunMode: aRunMode [
	"Answers why it is refused, or nil."

	aRunMode hasAgent ifFalse: [ ^ self removeAgent ].
	self hasAgent
		ifFalse: [ ^ self addAgent: self firstOfferedAgentKind runMode: aRunMode ].
	(aRunMode refusalToRun: draftSpec agentKind)
		ifNotNil: [ :aReason | ^ aReason ].
	draftSpec agent
		runMode: aRunMode;
		terminalApplication: nil.
	^ nil
]

{ #category : 'initialization' }
GtLWorkSessionRequest >> setWorkbench: aWorkbench profile: aProfile [
	workbench := aWorkbench.
	title := ''.
	prompt := ''.
	self profile: aProfile
]

{ #category : 'conversation' }
GtLWorkSessionRequest >> setsAsideOtherTranscripts [
	^ self keepsOriginalTranscript not
		and: [ draftSpec runModeOrNoAgent setsAsideOtherTranscriptsOfAContinuedConversation ]
]

{ #category : 'validating' }
GtLWorkSessionRequest >> sharedAgentFolderNotes [
	"Work sessions sharing an agent folder share what their agent keeps of it only within one place of the agent's data: another place than that of a work session on the folder is a note, not a refusal (GtLAgentKind>>#sharedAgentFolderNotesFor:with:in:)."

	^ draftSpec agentKind
		ifNil: [ #() ]
		ifNotNil: [ :aKind | 
			aKind
				sharedAgentFolderNotesFor: draftSpec
				with: self agentFolderUsers
				in: workbench ]
]

{ #category : 'validation' }
GtLWorkSessionRequest >> sharedFolderServerProblemsFor: aSpec in: anAgentFolder [
	"Two work sessions that write their MCP servers into one agent folder's .mcp.json cannot both name a server without its port: one key would serve both, and the last launch would point both agents at its image."

	| theMine |
	theMine := aSpec agentKind mcpDelivery folderServerNamesOf: self mcpServers.
	theMine ifEmpty: [ ^ #() ].
	^ (workbench workSessions
		select: [ :each | 
			each spec agentKind notNil
				and: [ each agentFolder notNil
						and: [ each agentFolder directory = anAgentFolder directory ] ] ])
		flatCollect: [ :each | 
			((each spec agentKind mcpDelivery folderServerNamesOf: each mcpServers)
				select: [ :aName | theMine includes: aName ])
				ifEmpty: [ #() ]
				ifNotEmpty: [ :theShared | 
					{GtLRequestProblem
							source: 'Agent folder'
							text: each name , ' writes its MCP server ' , theShared first
									, ' into this agent folder''s .mcp.json too: one key cannot point both agents at their images; give the server a name with <port> (serverName), or choose another MCP delivery or folder'} ] ]
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> skillSources [
	^ (draftSpec configurationParts
		detect: [ :each | each isSkills ]
		ifNone: [ nil ]) ifNil: [ #() ] ifNotNil: [ :aPart | aPart sources ]
]

{ #category : 'editing' }
GtLWorkSessionRequest >> skillSources: aCollectionOfPaths [
	draftSpec agent
		configurationParts: (draftSpec configurationParts reject: [ :each | each isSkills ])
				asOrderedCollection.
	aCollectionOfPaths
		ifNotEmpty: [ draftSpec configurationParts add: (GtLSkillsPart sources: aCollectionOfPaths) ].
	self fitTheDefaultAgentFolder
]

{ #category : 'specs' }
GtLWorkSessionRequest >> spec [
	"A spec is a snapshot: later edits of the request, of the profile or of an instructions page never reach a created work session. Its image source names the GT release its rule gives now (GtLImageSource>>#resolveIn:). It records what its agent keeps of the workbench's settings, as they are now (recordWorkbenchSettingsIn:)."

	| aSpec |
	aSpec := draftSpec snapshot.
	aSpec imageSource resolveIn: workbench.
	aSpec agent
		configurationParts: (aSpec configurationParts
				collect: [ :each | each resolvedIn: workbench lepiterDatabase ])
				asOrderedCollection.
	explicitPorts
		keysAndValuesDo: [ :aName :aPort | (aSpec serviceNamed: aName) ifNotNil: [ :aService | aService port: aPort ] ].
	aSpec image codePolicy: self codePolicy specCopy.
	aSpec agentKind
		ifNotNil: [ :aKind | aKind recordWorkbenchSettingsIn: workbench ].
	self addAgentConfigurationStepTo: aSpec.
	^ aSpec
]

{ #category : 'conversation' }
GtLWorkSessionRequest >> startANewConversation [
	conversationChoice := #new.
	conversationToContinue := nil.
	self adoptConversationTitle: ''
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> startingRunModeChoice [
	"Where my profile starts my agent: where the workbench runs a new agent of its kind (GtLWorkbenchSettings>>#runModeFor:); no agent for a profile without one."

	^ profile template agentKind
		ifNil: [ GtLNoAgentRunMode new formChoice ]
		ifNotNil: [ :aKind | (workbench settings runModeFor: aKind) formChoice ]
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> title [
	^ title
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> title: aString [
	title := aString
]

{ #category : 'private' }
GtLWorkSessionRequest >> unknownFamiliesText: theFamilies [
	^ 'unknown model families ' , (', ' join: theFamilies) , ': the families are '
		, (', ' join: GtLClaudeSetup modelFamilies)
]

{ #category : 'editing - agent folder' }
GtLWorkSessionRequest >> useAgentFolderChoice: aChoice text: aString [
	"One of the agent folder policies the form offers (GtLFormChoices class>>#choicesUnder:), with the text of its field (the path of an existing folder)."

	^ (GtLFormChoices classUnder: GtLAgentFolderPolicy at: aChoice)
		useFormText: aString
		in: self
]

{ #category : 'editing' }
GtLWorkSessionRequest >> useAgentFolderInsideTheWorkSession [
	self agentFolderPolicy: GtLInsideWorkSessionAgentFolderPolicy new
]

{ #category : 'editing' }
GtLWorkSessionRequest >> useAgentKind: anAgentKind [
	"Another agent in the same run mode: the parts no agent owns stay (instructions and the other configuration parts, MCP servers, environment, folder policy), the agent's own settings are anAgentKind's, completed from the workbench. Without an agent, anAgentKind starts from its defaults in a Terminal."

	^ self
		edit: 'useAgentKind:'
		of: #agent
		do: [ self setAgentKind: anAgentKind ]
]

{ #category : 'editing' }
GtLWorkSessionRequest >> useAgentKindChoice: aChoice [
	"One of offeredChoicesOf: #agentKind: an agent kind's choice (#claudeCode), or #noAgent. The agent the request has already stays as it is."

	^ self
		edit: 'useAgentKindChoice:'
		of: #agent
		do: [ aChoice = GtLNoAgentRunMode new formChoice
				ifTrue: [ self removeAgent ]
				ifFalse: [ aChoice = self agentKindChoice
						ifTrue: [ nil ]
						ifFalse: [ self
								choice: aChoice
								among: (self offeredChoicesOf: #agentKind)
								under: GtLAgentKind
								named: 'agent'
								do: [ :aClass | self setAgentKind: (self kindToChoose: aClass) ] ] ] ]
]

{ #category : 'private - agent' }
GtLWorkSessionRequest >> useClaudeCodeIn: aRunMode [
	"Answers why it is refused, or nil."

	self hasAgent
		ifFalse: [ ^ self addAgent: GtLClaudeCodeAgentKind new runMode: aRunMode ].
	self claudeAgentKind
		ifNil: [ (self setAgentKind: (self kindToChoose: GtLClaudeCodeAgentKind))
				ifNotNil: [ :aReason | ^ aReason ] ].
	^ self setRunMode: aRunMode
]

{ #category : 'settings' }
GtLWorkSessionRequest >> useClaudeInTerminal [
	"Claude Code in a Terminal: a Claude Code agent keeps its settings, another agent or none gets Claude Code's defaults. The terminal is left to the host, which opens its own at launch."

	^ self
		edit: 'useClaudeInTerminal'
		of: #agent
		do: [ self useClaudeCodeIn: GtLTerminalRunMode new ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> useClaudeSetup: aClaudeSetup [
	"Any Claude settings for the session, offered by the workbench or not: the way around the setting claudeSetupTypes for a script. The request gets a copy. A setup without a Claude folder of its own keeps the request's folder; its own goes through the rules of a typed folder (claudeFolderOf:), and one they refuse stays a problem. The workbench's claudeFolder is not applied again. The setup takes what else it lacks from the workbench (Bedrock's values)."

	^ self
		edit: 'useClaudeSetup:'
		of: #claudeSetup
		do: [ self
				claudeRefusalOr: [ :aKind | 
					| aSetup |
					aSetup := aClaudeSetup copy.
					aSetup
						claudeFolder: (aClaudeSetup claudeFolder
								ifNil: [ aKind setup ifNotNil: [ :aCurrent | aCurrent claudeFolder ] ]
								ifNotNil: [ :aPath | self claudeFolderOf: aPath ]).
					self setClaudeSetup: aSetup ] ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> useClaudeSetupChoice: aChoice [
	"One of offeredChoicesOf: #claudeSetup: the Claude settings the workbench writes for the session, as it offers them (claudeSetupTypes). The Claude folder stays. A choice it does not offer is refused with the reason; a script sets it with useClaudeSetup:."

	^ self
		edit: 'useClaudeSetupChoice:'
		of: #claudeSetup
		do: [ self
				claudeRefusalOr: [ :aKind | 
					(self refusalOfSetupTypeChoice: aChoice)
						ifNil: [ self
								choice: aChoice
								among: (self offeredChoicesOf: #claudeSetup)
								under: GtLClaudeSetup
								named: GtLClaudeCodeAgentKind setupTypeNoun
								do: [ :aClass | 
									self
										setClaudeSetup: (aClass new
												claudeFolder: (aKind setup ifNotNil: [ :aSetup | aSetup claudeFolder ]);
												yourself) ] ] ] ]
]

{ #category : 'editing' }
GtLWorkSessionRequest >> useClaudeThroughAcp [
	"Claude Code through ACP: a Claude Code agent keeps its settings, another agent or none gets Claude Code's defaults."

	^ self
		edit: 'useClaudeThroughAcp'
		of: #agent
		do: [ self useClaudeCodeIn: GtLAcpRunMode new ]
]

{ #category : 'code policy' }
GtLWorkSessionRequest >> useCodePolicyChoice: aChoice [
	"One of offeredChoicesOf: #codePolicy."

	^ self
		edit: 'useCodePolicyChoice:'
		of: #codePolicy
		do: [ self
				choice: aChoice
				under: GtLCodePolicy
				named: 'workbench code'
				do: [ :aClass | 
					codePolicy := aClass new.
					nil ] ]
]

{ #category : 'private - agent' }
GtLWorkSessionRequest >> useCodexIn: aRunMode [
	"Answers why it is refused, or nil. Another agent first takes the run mode, which it can run in, so that Codex replaces it in that mode."

	(aRunMode refusalToRun: GtLCodexAgentKind new)
		ifNotNil: [ :aReason | ^ aReason ].
	self hasAgent
		ifFalse: [ ^ self addAgent: GtLCodexAgentKind new runMode: aRunMode ].
	self codexAgentKind
		ifNil: [ draftSpec agent
				runMode: aRunMode;
				terminalApplication: nil.
			^ self setAgentKind: (self kindToChoose: GtLCodexAgentKind) ].
	^ self setRunMode: aRunMode
]

{ #category : 'settings' }
GtLWorkSessionRequest >> useCodexInTerminal [
	"Codex in a Terminal: a Codex agent keeps its settings, another agent or none gets Codex's defaults."

	^ self
		edit: 'useCodexInTerminal'
		of: #agent
		do: [ self useCodexIn: GtLTerminalRunMode new ]
]

{ #category : 'codex settings' }
GtLWorkSessionRequest >> useCodexSetup: aCodexSetup [
	"Any sign-in type, offered by the workbench or not: the way around the setting codexSetupTypes for a script."

	^ self
		edit: 'useCodexSetup:'
		of: #codexSetup
		do: [ self setCodexSetup: aCodexSetup ]
]

{ #category : 'codex settings' }
GtLWorkSessionRequest >> useCodexSetupChoice: aChoice [
	"One of offeredChoicesOf: #codexSetup: the sign-in types the workbench offers (codexSetupTypes); a script sets another with useCodexSetup:."

	^ self
		edit: 'useCodexSetupChoice:'
		of: #codexSetup
		do: [ self
				codexRefusalOr: [ :aKind | 
					self
						choice: aChoice
						among: (self offeredChoicesOf: #codexSetup)
						under: GtLCodexSetup
						named: 'Codex sign-in type'
						do: [ :aClass | self setCodexSetup: aClass new ] ] ]
]

{ #category : 'settings' }
GtLWorkSessionRequest >> useCodexThroughAcp [
	"Codex through ACP: a Codex agent keeps its settings, another agent or none gets Codex's defaults."

	^ self
		edit: 'useCodexThroughAcp'
		of: #agent
		do: [ self useCodexIn: GtLAcpRunMode new ]
]

{ #category : 'settings' }
GtLWorkSessionRequest >> useCopyOfInstallation: aPath [
	"Keeps the copy plan and pre-copy hooks of the profile's copy source when there is one."

	| aSource |
	aSource := draftSpec imageSource formChoice = #copyOfInstallation
			ifTrue: [ self copyOf: draftSpec imageSource ]
			ifFalse: [ GtLCopyInstallationImageSource new ].
	self imageSource: (aSource path: (aPath ifEmpty: [ nil ]))
]

{ #category : 'settings' }
GtLWorkSessionRequest >> useExistingAgentFolder: aPath [
	"An agent folder the user has, named by an absolute path and stored by its real path (GtLWorkbenchLayout>>#realPathOf:), so that one folder has one path for the other work sessions on it, its trust entry and the project of its conversations, as Claude Code names it."

	| aText |
	aText := (aPath ifNil: [ '' ]) trimBoth.
	self
		agentFolderPolicy: (GtLExistingAgentFolderPolicy
				path: (aText isEmpty
						ifTrue: [ nil ]
						ifFalse: [ (workbench system host isAbsolutePath: aText)
								ifTrue: [ workbench layout realPathOf: aText ]
								ifFalse: [ aText ] ]))
]

{ #category : 'settings' }
GtLWorkSessionRequest >> useExistingInstallation: aPath [
	self imageSource: (GtLExistingInstallationImageSource path: (aPath ifEmpty: [ nil ]))
]

{ #category : 'settings' }
GtLWorkSessionRequest >> useImageChoice: aChoice text: aString [
	"One of offeredChoicesOf: #imageSource, with the text of its field in the form (a release tag, a path, a version)."

	^ self
		edit: 'useImageChoice:text:'
		of: #imageSource
		do: [ self
				choice: aChoice
				under: GtLImageSource
				named: 'image source'
				do: [ :aClass | 
					aClass useFormText: aString in: self.
					nil ] ]
]

{ #category : 'instructions' }
GtLWorkSessionRequest >> useInstructionsPage: aTitle [
	self setInstructionsPart: (GtLInstructionsPart pageTitled: aTitle text: self instructions)

]

{ #category : 'instructions' }
GtLWorkSessionRequest >> useInstructionsText: aString [
	"Instructions given as text, without a page."

	self setInstructionsPart: (GtLInstructionsPart text: aString)

]

{ #category : 'settings' }
GtLWorkSessionRequest >> useLatestRelease [
	self useReleaseChoice: GtLReleaseChoice latest
]

{ #category : 'settings' }
GtLWorkSessionRequest >> useLocalBuild: aVersion [
	"Keeps the installer, iceberg, world and timeout parameters of the profile's local build source when there is one, as useCopyOfInstallation: keeps the copy plan."

	| aSource |
	aSource := draftSpec imageSource formChoice = #localBuild
			ifTrue: [ self copyOf: draftSpec imageSource ]
			ifFalse: [ GtLLocalBuildImageSource new ].
	self
		imageSource: (aSource buildVersion: (aVersion ifEmpty: [ 'bleeding-edge' ]))
]

{ #category : 'mcp servers' }
GtLWorkSessionRequest >> useMcpDeliveryChoice: aChoice [
	"One of offeredChoicesOf: #mcpDelivery: the agent kind takes it, among the choices the workbench offers for the request's run mode, or says why not (Codex has one way only)."

	^ self
		edit: 'useMcpDeliveryChoice:'
		of: #mcpDelivery
		do: [ draftSpec agentKind
				ifNil: [ 'the request has no agent: it has no MCP delivery' ]
				ifNotNil: [ :aKind | 
					aKind
						useMcpDeliveryChoice: aChoice
						among: (aKind
								offeredMcpDeliveryChoicesFor: draftSpec runModeOrNoAgent
								in: workbench)
						in: draftSpec runModeOrNoAgent ] ]
]

{ #category : 'editing' }
GtLWorkSessionRequest >> useMemory: aString [
	"The memory of the request's agent as a script or launchWorkSession names it: for Claude Code agentFolder, off, a memory folder's name or an absolute path (claudeMemory:); for Codex codexHome, on or off (codexMemories:), the words in any case, since Codex keeps memories per Codex home. Answers me; a refusal is lastRefusal."

	self claudeAgentKind ifNotNil: [ ^ self claudeMemory: aString ].
	self codexAgentKind
		ifNotNil: [ ^ (aString isString
				and: [ GtLCodexSettings memoriesChoices
						anySatisfy: [ :each | each sameAs: aString trimBoth ] ])
				ifTrue: [ self
						codexMemories: (GtLCodexSettings memoriesChoices
								detect: [ :each | each sameAs: aString trimBoth ]) ]
				ifFalse: [ self
						edit: 'useMemory:'
						of: #codexMemories
						do: [ 'no Codex memories ' , aString printString
								, ': codexHome, on or off (' , GtLCodexSettings memoriesNote , ')' ] ] ].
	^ self
		edit: 'useMemory:'
		of: #agent
		do: [ 'this request has no agent: it keeps no memory' ]
]

{ #category : 'settings' }
GtLWorkSessionRequest >> useNewAgentFolder [
	self agentFolderPolicy: GtLNewAgentFolderPolicy new
]

{ #category : 'settings' }
GtLWorkSessionRequest >> useNoAgent [
	^ self
		edit: 'useNoAgent'
		of: #agent
		do: [ self removeAgent ]
]

{ #category : 'claude settings' }
GtLWorkSessionRequest >> usePermissionModeChoice: aKey [
	"One of offeredChoicesOf: #permissionMode."

	^ self
		edit: 'usePermissionModeChoice:'
		of: #permissionMode
		do: [ self refusalToUsePermissionMode: aKey ]
]

{ #category : 'settings' }
GtLWorkSessionRequest >> useProfileImageSource [
	self imageSource: (self copyOf: profile template imageSource)
]

{ #category : 'settings' }
GtLWorkSessionRequest >> useReleaseChoice: aReleaseChoice [
	"Which GT release the new image downloads; the platform a release source names stays. The tag is resolved for the spec (spec), so a draft kept for days still follows its rule."

	self useReleaseChoice: aReleaseChoice knownFrom: #named
]

{ #category : 'settings' }
GtLWorkSessionRequest >> useReleaseChoice: aReleaseChoice knownFrom: anOrigin [
	| aPlatform |
	aPlatform := draftSpec imageSource formChoice = #release
			ifTrue: [ draftSpec imageSource releasePlatform ].
	self
		imageSource: ((GtLReleaseImageSource choice: aReleaseChoice knownFrom: anOrigin)
				releasePlatform: aPlatform;
				yourself)
]

{ #category : 'settings' }
GtLWorkSessionRequest >> useReleaseImage: aText [
	"A GT release: a tag, latest, workbenchImage, or empty for the workbench setting GT release of new agent images, as the form's box and launchWorkSession's releaseTag give it (GtLReleaseChoice class>>#fromText:)."

	self useReleaseChoice: (GtLReleaseChoice fromText: aText)
]

{ #category : 'editing' }
GtLWorkSessionRequest >> useRunMode: aRunMode [
	"How the agent runs, keeping the agent and its settings; a mode the agent cannot run in is refused with the reason. Without an agent, the first agent kind offered starts from its defaults; GtLNoAgentRunMode removes the agent (useNoAgent)."

	^ self
		edit: 'useRunMode:'
		of: #agent
		do: [ self setRunMode: aRunMode ]
]

{ #category : 'editing' }
GtLWorkSessionRequest >> useRunModeChoice: aChoice [
	"One of offeredChoicesOf: #runMode: #terminal, #acp or #noAgent, and the choices of a client's run modes. The agent stays; without one, the first agent kind offered starts from its defaults."

	^ self
		edit: 'useRunModeChoice:'
		of: #agent
		do: [ self
				choice: aChoice
				under: GtLAgentRunMode
				named: 'run mode'
				do: [ :aClass | 
					aClass useFormChoiceIn: self.
					lastRefusal ifNotNil: [ :aProblem | aProblem text ] ] ]
]

{ #category : 'settings' }
GtLWorkSessionRequest >> useSharedAgentFolder: aName [
	"A shared agent folder <root>/agents-shared/<name>, made at the first start that uses it; an empty name is the default one."

	self
		agentFolderPolicy: (GtLSharedAgentFolderPolicy
				named: ((aName ifNil: [ '' ]) trimBoth ifEmpty: [ nil ]))
]

{ #category : 'settings' }
GtLWorkSessionRequest >> useTheSettingsRelease [
	self useReleaseChoice: GtLReleaseChoice workbenchSetting
]

{ #category : 'settings' }
GtLWorkSessionRequest >> useTypedRelease: aText [
	"The text of the New session form's release box: as useReleaseImage:, but a fixed tag in it is known as typed (GtLReleaseImageSource>>#origin)."

	self useReleaseChoice: (GtLReleaseChoice fromText: aText) knownFrom: #typed
]

{ #category : 'settings' }
GtLWorkSessionRequest >> useWindowChoice: aKey [
	"One of offeredChoicesOf: #window: #gtWindow, #windowLater or #headless."

	^ self
		edit: 'useWindowChoice:'
		of: #window
		do: [ (GtLWindowChoice all
				detect: [ :each | each key asString = aKey asString ]
				ifNone: [ nil ])
				ifNil: [ GtLFormChoices
						refusalOf: aKey
						among: GtLWindowChoice formChoices
						named: 'window' ]
				ifNotNil: [ :aWindowChoice | 
					aWindowChoice applyTo: self.
					nil ] ]
]

{ #category : 'settings' }
GtLWorkSessionRequest >> useWorkbenchImageRelease [
	self useReleaseChoice: GtLReleaseChoice workbenchImage
]

{ #category : 'accessing - agent folder' }
GtLWorkSessionRequest >> usesTheDefaultAgentFolder [
	"Whether the setting Default shared agent folder decides my agent folder: no edit chose one."

	^ usesTheDefaultAgentFolder == true
]

{ #category : 'validating' }
GtLWorkSessionRequest >> validate [
	"My problems, the refused edits first: Create is refused while there is one."

	| aSpec theProblems |
	aSpec := self spec.
	theProblems := OrderedCollection withAll: self refusals values.
	workbench readOnlyRefusal
		ifNotNil: [ :aReason | theProblems add: (GtLRequestProblem source: 'Workbench' text: aReason) ].
	(self namingPolicy problemsFor: self)
		do: [ :aText | theProblems add: (GtLRequestProblem source: 'Folder name' text: aText) ].
	aSpec allStrategies
		do: [ :aStrategy | 
			(aStrategy problemsFor: self)
				do: [ :aText | theProblems add: (GtLRequestProblem source: aStrategy label text: aText) ] ].
	(self codePolicyProblemsOf: aSpec)
		do: [ :aText | theProblems add: (GtLRequestProblem source: 'Agent image code' text: aText) ].
	aSpec agentKind
		ifNotNil: [ :aKind | 
			(aKind problemsIn: workbench folder: (self existingAgentFolderOf: aSpec))
				do: [ :aText | theProblems add: (GtLRequestProblem source: aKind label text: aText) ] ].
	self conversationProblems
		do: [ :aText | theProblems add: (GtLRequestProblem source: 'Conversation' text: aText) ].
	(GtLMcpServerConfiguration problemsOfAll: self mcpServers)
		, (aSpec runModeOrNoAgent
				problemsOfMcpServers: self mcpServers
				for: aSpec agentKind)
		do: [ :aText | theProblems add: (GtLRequestProblem source: 'MCP servers' text: aText) ].
	(workbench portAllocator problemsForExplicitPorts: explicitPorts name: nil)
		, (workbench portAllocator problemsForPortsOf: aSpec name: nil)
		do: [ :aText | theProblems add: (GtLRequestProblem source: 'Ports' text: aText) ].
	theProblems addAll: (self agentFolderProblemsFor: aSpec).
	aSpec agentConfigurationProblems
		do: [ :aText | theProblems add: (GtLRequestProblem source: 'Agent folder' text: aText) ].
	aSpec imageSideStrategyProblems
		do: [ :aText | theProblems add: (GtLRequestProblem source: 'Startup steps' text: aText) ].
	theProblems addAll: self runningImagesProblems.
	^ theProblems asArray
]

{ #category : 'settings' }
GtLWorkSessionRequest >> vmMode: aSymbol [
	draftSpec image vmMode: aSymbol
]

{ #category : 'settings' }
GtLWorkSessionRequest >> windowChoice [
	"The choice the settings are closest to (GtLWindowChoice)."

	^ GtLWindowChoice closestTo: draftSpec
]

{ #category : 'accessing' }
GtLWorkSessionRequest >> workbench [
	^ workbench
]
