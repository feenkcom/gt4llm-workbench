"
I test how work session folders are named: by the naming policy whatever the title, or by a folder name the user gives, and why a given name is refused.

The examples cover:
- the default name `session-<yyyymmdd>-<hhmm>-<4 base-36 characters>` ({{gtClass:GtLWorkSessionNamingPolicy}}) names the session folder and its agent folder whatever the title, and the lists show the title ({{gtMethod:GtLWorkbenchNamingExamples>>#newSessionFoldersAreNamedSessionStampAndShortIdWhateverTheTitle}})
- a folder name given with the request ({{gtClass:GtLExplicitNamingPolicy}}) names the session folder, the agent folder and the work session's id, and wins over a client's naming policy ({{gtMethod:GtLWorkbenchNamingExamples>>#anExplicitFolderNameNamesTheSessionAndTheAgentFolder}})
- the New session form and the launch tool take a folder name
- a given name is refused when it has characters unsafe for the file system or for Claude's project folder, or more than 64 characters ({{gtMethod:GtLWorkbenchNamingExamples>>#anExplicitFolderNameMustBeSafeForTheFileSystemAndClaude}})
- a given name is refused when its folder exists, also when Claude's project slug of the name equals that of an existing folder ({{gtMethod:GtLWorkbenchNamingExamples>>#anExplicitFolderNameThatClaudeTakesForAnExistingFolderIsRefused}})
- the name is chosen when the plan of Create is made, and is the work session's id from its first line on ({{gtMethod:GtLWorkbenchNamingExamples>>#theTargetOfACreateKeepsTheIdItsPlanGaveIt}}); a name another work session holds refuses Create before its first line, also when that folder is gone from disk ({{gtMethod:GtLWorkbenchNamingExamples>>#aNameAnotherWorkSessionHoldsRefusesCreateBeforeItsFirstLine}}), and a name taken between the plan and its Run refuses the Run ({{gtMethod:GtLWorkbenchNamingExamples>>#aNameTakenBetweenThePlanAndItsSubmitRefusesTheSecondCreate}})
- Delete forgets the work session's category, so a later session of the same name starts in Uncategorised

{{gtExample:GtLWorkbenchNamingExamples>>#anExplicitFolderNameMustBeSafeForTheFileSystemAndClaude|codeExpanded=false|previewExpanded=true|previewHeight=300}}
"
Class {
	#name : 'GtLWorkbenchNamingExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
}

{ #category : 'examples' }
GtLWorkbenchNamingExamples >> aNameAnotherWorkSessionHoldsRefusesCreateBeforeItsFirstLine [
	"The session is named when the plan of its Create is made: a name that another work session of the workbench holds is not given again, even when that session's folder is gone from disk. The Create is refused before its first journal line, so nothing of the second session exists."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.14 a folder name that another work session of the workbench holds refuses Create before its first journal line, also when that session''s folder is gone from disk, and no row is added'>
	| aWorkbench aFirst aSecond |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFirst := aWorkbench
			create: ((GtLWorkbenchExamples new requestIn: aWorkbench)
					folderName: 'parser-flake';
					yourself).
	self assert: aFirst isDone description: [ aFirst summary ].
	aFirst workSession directory deleteAll.
	(aFirst workSession directory fileSystem
		referenceTo: aFirst workSession spec agentFolder) deleteAll.
	aSecond := aWorkbench
			create: ((GtLWorkbenchExamples new requestIn: aWorkbench)
					folderName: 'parser-flake';
					yourself).
	self assert: aSecond isRefused description: [ aSecond summary ].
	self
		assert: (aWorkbench operationEnvironment workbenchTarget journal operations
				noneSatisfy: [ :each | each id = aSecond id ]).
	self
		assert: aSecond reason
		equals: 'another work session is named parser-flake'.
	self assert: (aWorkbench layout sessionsDirectory / 'parser-flake') exists not.
	self
		assert: (aWorkbench workSessions collect: [ :each | each name ]) asArray
		equals: #('parser-flake').
	self assert: (aWorkbench workSessions includes: aFirst workSession).
	^ aSecond
]

{ #category : 'examples' }
GtLWorkbenchNamingExamples >> aNameTakenBetweenThePlanAndItsSubmitRefusesTheSecondCreate [
	"Two requests of one folder name are shown as plans before either runs: both plans name the session parser-flake. The first Create takes the name at its submit, before it made its folder; the second is refused at its submit, before its first journal line, and adds no row. Shown again, its plan is refused at once: the folder of that name exists now."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.14 a name taken between the plan of Create and its submit refuses the submit before the first journal line: two Creates never hold one name, and the refused one adds no row'>
	| aWorkbench aScheduler aFirstRequest aSecondRequest aFirstPlan aSecondPlan aFirst aSecond theCreates |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aScheduler := GtLSteppedScheduler new.
	aWorkbench system scheduler: aScheduler.
	aFirstRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			folderName: 'parser-flake';
			yourself.
	aSecondRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			folderName: 'parser-flake';
			yourself.
	aFirstPlan := aFirstRequest preview.
	aSecondPlan := aSecondRequest preview.
	self assert: aFirstPlan plan targetId equals: 'parser-flake'.
	self assert: aSecondPlan plan targetId equals: 'parser-flake'.
	aFirst := aWorkbench create: aFirstRequest previewed: aFirstPlan.
	aSecond := aWorkbench create: aSecondRequest previewed: aSecondPlan.
	aScheduler runNext.
	self assert: aFirst isDone description: [ aFirst summary ].
	self assert: aSecond isRefused.
	self
		assert: aSecond reason
		equals: 'the name parser-flake was taken since the plan was made: show the plan again'.
	self assert: aWorkbench workSessions asArray equals: {aFirst workSession}.
	theCreates := aWorkbench operationEnvironment workbenchTarget journal
			operations select: [ :each | each kindKey = #create ].
	self
		assert: (theCreates collect: [ :each | each id ]) asArray
		equals: {aFirst id}.
	self
		assert: (aSecondRequest preview reason
				includesSubstring: 'sessions/parser-flake exists already').
	^ aSecond
]

{ #category : 'examples' }
GtLWorkbenchNamingExamples >> anExplicitFolderNameCreatedMeanwhileFailsBeforeAnythingExists [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.14 a session folder of the given name created between the validation and the folder step fails Create at Create session folder: no other name is tried, the user''s folder is left as it was, no descriptor and no agent folder are written, and no row stays'>
	| aWorkbench aScheduler aRequest anOperation aFolder |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aScheduler := GtLSteppedScheduler new.
	aWorkbench system scheduler: aScheduler.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest folderName: 'parser-flake'.
	anOperation := aWorkbench create: aRequest.
	aFolder := (aWorkbench layout sessionsDirectory / 'parser-flake')
			ensureCreateDirectory.
	aScheduler runNext.
	self assert: anOperation isFailed.
	self
		assert: anOperation summary
		equals: 'Create failed at Create session folder: the session folder parser-flake exists already'.
	self assert: aFolder children isEmpty.
	self assert: (aWorkbench layout agentsDirectory / 'parser-flake') exists not.
	self assert: aWorkbench workSessions isEmpty.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchNamingExamples >> anExplicitFolderNameMustBeSafeForTheFileSystemAndClaude [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.14 a folder name has only lower-case letters a-z, digits and -, at most 64 characters, and neither starts nor ends with -: _ and. would share a Claude project folder with another name, upper case would be one folder on a case-insensitive volume, and / or .. would leave the sessions folder'>
	| aRequest |
	aRequest := GtLWorkbenchExamples new request.
	#('My folder' '../x' '.x' 'a/b' 'a_b' 'a.b' 'Parser' 'café' '-x' 'x-')
		, {String new: 65 withAll: $a}
		do: [ :aName | 
			aRequest folderName: aName.
			self
				assert: (self folderNameProblemsOf: aRequest) notEmpty
				description: [ aName , ' is accepted' ] ].
	aRequest folderName: 'a_b'.
	self
		assert: (self folderNameProblemsOf: aRequest)
		equals: #('''a_b'' may only have lower-case letters a-z, digits and -').
	aRequest folderName: (String new: 65 withAll: $a).
	self
		assert: (self folderNameProblemsOf: aRequest)
		equals: #('it has 65 characters, at most 64').
	{String new: 64 withAll: $a.
		'session-20261209-1827-sx3t'.
		'parser-flake-2'}
		do: [ :aName | 
			aRequest folderName: aName.
			self assert: (self folderNameProblemsOf: aRequest) isEmpty ].
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchNamingExamples >> anExplicitFolderNameNamesTheSessionAndTheAgentFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.14 a folder name given with the request names the session folder and its new agent folder: the work session''s name, id and descriptor id are that name, and its title stays the user''s; a Create plan built before the name was given is stale'>
	| aWorkbench aRequest aWorkSession aJson aDigest |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest folderName: '  '.
	self assert: aRequest folderName isNil.
	self assert: aRequest namingPolicy class equals: GtLWorkSessionNamingPolicy.
	aDigest := aRequest planDigest.
	aRequest folderName: ' parser-flake '.
	self assert: aRequest folderName equals: 'parser-flake'.
	self assert: aRequest planDigest ~= aDigest.
	self assert: aRequest validate isEmpty.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	self assert: aWorkSession name equals: 'parser-flake'.
	self assert: aWorkSession id equals: 'parser-flake'.
	self
		assert: aWorkSession directory
		equals: aWorkbench layout sessionsDirectory / 'parser-flake'.
	self
		assert: aWorkSession agentFolder directory
		equals: aWorkbench layout agentsDirectory / 'parser-flake'.
	aJson := GtLCanonicalJson
			readFile: aWorkSession directory / GtLWorkSessionDescriptor fileName.
	self assert: (aJson at: 'id') equals: 'parser-flake'.
	self assert: aWorkSession title equals: 'Fix the debugger'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchNamingExamples >> anExplicitFolderNameThatClaudeTakesForAnExistingFolderIsRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.14 a folder name that Claude would take for an existing folder is refused: Claude''s project folder replaces _ and. by -, so agents/session_1764666000 (made by a client''s naming policy) and sessions/my.project would share the Claude project of session-1764666000 and my-project'>
	| aWorkbench aRequest |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	(aWorkbench layout agentsDirectory / 'session_1764666000')
		ensureCreateDirectory.
	(aWorkbench layout sessionsDirectory / 'my.project') ensureCreateDirectory.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest folderName: 'session-1764666000'.
	self
		assert: (self newAgentFolderProblemsOf: aRequest)
		equals: #('an agent folder agents/session_1764666000 exists: choose Existing folder to use it, or another name').
	aRequest folderName: 'my-project'.
	self
		assert: (self folderNameProblemsOf: aRequest)
		equals: #('a session folder sessions/my.project exists already: choose another name').
	aRequest folderName: 'session-1764666001'.
	self assert: aRequest validate isEmpty.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchNamingExamples >> anExplicitFolderNameThatExistsIsRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.14 a folder name whose session folder exists (in any case) is refused, and the form keeps Create off; the new agent folder policy refuses one whose agents/<name> folder outlived its session unless the user chooses it as Existing folder, so two sessions never share a Claude project by accident'>
	| aWorkbench aRequest aForm |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	(aWorkbench layout sessionsDirectory / 'Parser-Flake') ensureCreateDirectory.
	(aWorkbench layout agentsDirectory / 'old-agent') ensureCreateDirectory.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest folderName: 'parser-flake'.
	self
		assert: (self folderNameProblemsOf: aRequest)
		equals: #('a session folder sessions/Parser-Flake exists already: choose another name').
	aForm := GtLWorkSessionRequestElement new request: aRequest.
	self assert: aForm isCreateEnabled not.
	aRequest folderName: 'old-agent'.
	self assert: (self folderNameProblemsOf: aRequest) isEmpty.
	self
		assert: (self newAgentFolderProblemsOf: aRequest)
		equals: #('an agent folder agents/old-agent exists: choose Existing folder to use it, or another name').
	aRequest
		useExistingAgentFolder: (aWorkbench layout agentsDirectory / 'old-agent') fullName.
	self assert: (self newAgentFolderProblemsOf: aRequest) isEmpty.
	self assert: aRequest validate isEmpty.
	aRequest useNewAgentFolder.
	aRequest folderName: nil.
	self assert: (self newAgentFolderProblemsOf: aRequest) isEmpty.
	aRequest
		folderName: 'old-agent';
		useNoAgent.
	self assert: (self newAgentFolderProblemsOf: aRequest) isEmpty.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchNamingExamples >> anExplicitFolderNameWinsOverAClientNamingPolicy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.14 agent-workbench/client-2.1 a folder name given with the request wins over the profile''s naming policy, also a client''s (run_<unix seconds>); without one the client''s policy names the folder, and the form''s caption shows its pattern'>
	| aWorkbench aProfile aNamed anUnnamed |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aProfile := aWorkbench profileNamed: 'Fake installation + Claude in Terminal'.
	aProfile namingPolicy: (GtLTimestampNamingPolicy new prefix: 'run_').
	aNamed := (aWorkbench
			create: ((GtLWorkbenchExamples new requestIn: aWorkbench)
					folderName: 'parser-flake';
					yourself)) workSession.
	anUnnamed := (aWorkbench
			create: (GtLWorkbenchExamples new requestIn: aWorkbench)) workSession.
	self assert: aNamed name equals: 'parser-flake'.
	self assert: (anUnnamed name matchesRegex: 'run_[0-9]+').
	self
		assert: (GtLWorkSessionRequestElement new
				request: (GtLWorkbenchExamples new requestIn: aWorkbench)) folderNameField
				captionText
		equals: 'Folder name  empty: run_<unix seconds>'.
	^ aNamed
]

{ #category : 'examples' }
GtLWorkbenchNamingExamples >> anExplicitNameLikeAnOlderTitleNamedFolderIsRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.14 a folder name is compared with the existing folders in Claude''s project slug, where every character but an ASCII letter or digit is -, in any case: the folders an earlier workbench named after titles with a space, + or an accent (sessions/Experiment 2, agents/Tests+é 1) refuse experiment-2 and tests---1, which would share their Claude conversations'>
	| aWorkbench aRequest |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	(aWorkbench layout sessionsDirectory / 'Experiment 2') ensureCreateDirectory.
	(aWorkbench layout agentsDirectory / 'Tests+é 1') ensureCreateDirectory.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest folderName: 'experiment-2'.
	self
		assert: (self folderNameProblemsOf: aRequest)
		equals: #('a session folder sessions/Experiment 2 exists already: choose another name').
	aRequest folderName: 'tests---1'.
	self
		assert: (self newAgentFolderProblemsOf: aRequest)
		equals: #('an agent folder agents/Tests+é 1 exists: choose Existing folder to use it, or another name').
	self
		assert: (GtLClaudeFolder slugOf: aWorkbench layout agentsDirectory / 'tests---1')
		equals: ((GtLClaudeFolder slugOf: aWorkbench layout agentsDirectory / 'Tests+é 1')
				copyReplaceAll: 'T'
				with: 't').
	aRequest folderName: 'experiment-3'.
	self assert: aRequest validate isEmpty.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchNamingExamples >> deletingASessionForgetsItsCategory [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.14 agent-workbench/request-4.12 Delete forgets the work session''s category, so a new session given the same folder name starts in Uncategorised'>
	| aWorkbench aRequest aWorkSession aJson aNew |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			folderName: 'parser-flake';
			yourself.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	aWorkbench addCategory: 'Parser'.
	aWorkbench put: aWorkSession intoCategory: 'Parser'.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	self assert: aWorkSession delete isDone.
	aJson := GtLCanonicalJson readFile: aWorkbench layout root / 'categories.json'.
	self assert: (aJson at: 'assignments') isEmpty.
	self assert: (aJson at: 'categories') asArray equals: #('Parser').
	aNew := (aWorkbench
			create: ((GtLWorkbenchExamples new requestIn: aWorkbench)
					folderName: 'parser-flake';
					useExistingAgentFolder: aWorkSession agentFolder directory fullName;
					yourself)) workSession.
	self assert: aNew name equals: 'parser-flake'.
	self
		assert: (aWorkbench categories categoryOf: aNew)
		equals: GtLWorkSessionCategories uncategorised.
	^ aWorkbench categories
]

{ #category : 'support' }
GtLWorkbenchNamingExamples >> folderNameProblemsOf: aRequest [
	^ ((aRequest validate select: [ :each | each source = 'Folder name' ])
		collect: [ :each | each text ]) asArray
]

{ #category : 'examples' }
GtLWorkbenchNamingExamples >> launchTakesAFolderName [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.14 agent-workbench/client-13.1 the launch tool takes an optional folderName that names the session folder; an unsafe or existing one refuses the launch with the reason and creates nothing'>
	| aWorkbench aTool aCall aRefused |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aTool := GtLLaunchWorkSessionTool new workbench: aWorkbench.
	self
		assert: (aTool magritteDescription children
				anySatisfy: [ :each | each accessor readSelector = #folderName ]).
	aCall := GtLWorkbenchMcpToolsExamples new
			call: aTool
			with: {'prompt' -> 'Find why the parser test is flaky'.
					'folderName' -> 'parser-flake'} asDictionary.
	self assert: aCall result isGtLlmErrorResult not.
	self
		assert: (aWorkbench workSessions collect: [ :each | each name ]) asArray
		equals: #('parser-flake').
	aRefused := {'Parser_flake'.
			'parser-flake'}
			collect: [ :aName | 
				GtLWorkbenchMcpToolsExamples new
					call: aTool
					with: {'prompt' -> 'x'.
							'folderName' -> aName} asDictionary ].
	self assert: (aRefused allSatisfy: [ :each | each result isGtLlmErrorResult ]).
	self
		assert: (aRefused first result targetObject errorMessage
				includesSubstring: 'may only have lower-case letters a-z, digits and -').
	self
		assert: (aRefused second result targetObject errorMessage
				includesSubstring: 'sessions/parser-flake exists already').
	self assert: aWorkbench workSessions size equals: 1.
	^ aCall
]

{ #category : 'support' }
GtLWorkbenchNamingExamples >> newAgentFolderProblemsOf: aRequest [
	^ ((aRequest validate
		select: [ :each | each source = GtLNewAgentFolderPolicy new label ])
		collect: [ :each | each text ]) asArray
]

{ #category : 'examples' }
GtLWorkbenchNamingExamples >> newSessionFoldersAreNamedSessionStampAndShortIdWhateverTheTitle [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.14 agent-workbench/client-1.4 a new session folder and its agent folder are named session-<yyyymmdd>-<hhmm>-<4 base-36 characters> whatever the title: the title the user gave, or else the first prompt, is what the lists show, never the folder name'>
	| aWorkbench aTitled anUntitled |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench system idGenerator: GtLIdGenerator new.
	aTitled := (aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench))
			workSession.
	anUntitled := (aWorkbench
			create: ((GtLWorkbenchExamples new requestIn: aWorkbench)
					title: nil;
					prompt: 'Find why the parser test is flaky';
					yourself)) workSession.
	{aTitled.
		anUntitled}
		do: [ :each | 
			self assert: (each name matchesRegex: 'session-20261202-1000-[0-9a-z]{4}').
			self assert: each directory basename equals: each name.
			self assert: each agentFolder directory basename equals: each name ].
	self assert: aTitled name ~= anUntitled name.
	self assert: aTitled title equals: 'Fix the debugger'.
	self assert: anUntitled title equals: 'Find why the parser test is flaky'.
	self
		assert: GtLWorkSessionNamingPolicy new label
		equals: 'session-<yyyymmdd>-<hhmm>-<4 base-36 characters>'.
	^ anUntitled
]

{ #category : 'examples' }
GtLWorkbenchNamingExamples >> newSessionFormTakesAFolderNameAndNamesThePattern [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.14 agent-workbench/request-11.1 the New session form has its Folder name field in a Folder name section at the end, collapsed, whose summary names the folder: its caption names the folder the profile''s policy makes when it is empty; typing a name sets the request''s folder name, and an unsafe one shows its problem and keeps Create off'>
	| aWorkbench aRequest aScripter aForm |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aScripter := GtLWorkbenchScripterExamples new
			scripterOn: (GtLWorkSessionRequestElement new request: aRequest)
			model: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self
		assert: aForm folderNameField captionText
		equals: 'Folder name  empty: session-<yyyymmdd>-<hhmm>-<4 base-36 characters>'.
	self assert: aForm isCreateEnabled.
	self assert: (aForm isSectionExpanded: #folder) not.
	self assert: (aScripter element query // #folderName) all isEmpty.
	self
		assert: (aForm summaryOf: #folder)
		equals: 'from the profile: session-<yyyymmdd>-<hhmm>-<4 base-36 characters>'.
	GtLWorkbenchRequestFormExamples new
		click: #'section-header-folder'
		in: aScripter.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Focus the folder name';
				id: #folderName ].
	aScripter
		typeStep: [ :s | 
			s
				label: 'Type an unsafe folder name';
				text: 'Parser_flake' ].
	aScripter pulseUntilReady.
	self assert: aRequest folderName equals: 'Parser_flake'.
	self
		assert: aForm problemTexts
		equals: #('Folder name: ''Parser_flake'' may only have lower-case letters a-z, digits and -').
	self assert: aForm isCreateEnabled not.
	aScripter
		doStep: [ :s | 
			s
				label: 'Select the folder name';
				block: [ (aForm query // #folderName) anyOne editor selecter all select ] ].
	aScripter
		typeStep: [ :s | 
			s
				label: 'Type a safe folder name over it';
				text: 'parser-flake' ].
	aScripter pulseUntilReady.
	self assert: aRequest folderName equals: 'parser-flake'.
	self assert: aForm isCreateEnabled.
	self assert: (aForm summaryOf: #folder) equals: 'parser-flake'.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchNamingExamples >> theTargetOfACreateKeepsTheIdItsPlanGaveIt [
	"The request names the work session when it makes the plan of Create, and keeps that name while it stays free, so the plan shown and the one Run submits name one work session. The target of that work session has the id from the plan on: the Create runs on it, journals under it, and the operation environment holds it under that id, which never changes."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a work session has its id when the plan of its Create is made: its target keeps that one id from the Create''s first line, and the Create is one of its operations under it'>
	| aWorkbench aRequest aPlan aTarget aCreate aReadBack |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aPlan := aRequest preview.
	aTarget := aPlan workSession operationTarget.
	self assert: aTarget id equals: aPlan workSession name.
	self assert: aRequest preview plan targetId equals: aTarget id.
	self assert: aTarget isRegistered not.
	aCreate := aWorkbench create: aRequest previewed: aPlan.
	self assert: aCreate isDone description: [ aCreate summary ].
	self assert: aCreate target == aTarget.
	self assert: aTarget id equals: aCreate workSession id.
	self assert: aTarget isRegistered.
	self
		assert: aCreate workSession directory
		equals: aWorkbench layout sessionsDirectory / aTarget id.
	aReadBack := aWorkbench operationEnvironment workbenchTarget journal
			operationAt: aCreate id.
	self assert: aReadBack plan targetId equals: aTarget id.
	self assert: (aTarget operations anySatisfy: [ :each | each id = aCreate id ]).
	^ aTarget
]
