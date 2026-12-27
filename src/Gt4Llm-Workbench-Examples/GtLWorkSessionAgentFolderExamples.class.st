"
I test how the agent folder of a work session is written, and how Refresh configuration writes it again.

They cover:
- a new agent folder gets skills, sub-agents, rules, settings and a client's part, which the agent image writes at its start and records in its manifest
- an existing folder keeps the user's files and gets its settings merged
- trusting a folder in Claude's .claude.json ({{gtClass:GtLClaudeTrustFile}}) changes only its trust entry, keeping the other keys and their order
- Refresh configuration renders again and rewrites only the workbench's stale files: it keeps a file the user edited, never calls a merged file edited, and changes nothing when nothing changed
- a Refresh configuration cancelled after its render leaves the folder to the next start of the image
- a memory workbench keeps its workbench agent folder in memory, so an example never writes into the real home

They run on the memory workbench of {{gtClass:GtLWorkbenchExamples}}. The example below shows the new agent folder: the files the agent image wrote into it.

{{gtExample:GtLWorkSessionAgentFolderExamples>>#newAgentFolderGetsSkillsSubAgentsRulesSettingsAndAClientPart|codeExpanded=false|previewExpanded=true|previewShow=#gtChangesFor:|previewHeight=250}}
"
Class {
	#name : 'GtLWorkSessionAgentFolderExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples - agent folder' }
GtLWorkSessionAgentFolderExamples >> memoryWorkbenchKeepsItsWorkbenchAgentFolderInMemory [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-2.5 agent-workbench/rule-3 a workbench on a memory file system keeps its default workbench agent folder on that file system, under its environment''s home, so an example that forgets to set it never writes into the real home'>
	| aWorkbench aFolder |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench settings workbenchAgentFolder isNil.
	aFolder := aWorkbench workbenchAgentFolder.
	self assert: aFolder fileSystem == aWorkbench layout root fileSystem.
	self
		assert: aFolder path
		equals: (aWorkbench environment agentHome / 'gt' / 'Claude-workbench') path.
	self assert: aWorkbench workbenchAgent folder fileSystem == aWorkbench layout root fileSystem.
	^ aFolder
]

{ #category : 'examples - agent folder' }
GtLWorkSessionAgentFolderExamples >> newAgentFolderGetsSkillsSubAgentsRulesSettingsAndAClientPart [
	<gtExample>
	<return: #GtLAgentFolder>
	<gtLRequirement: 'agent-workbench/client-6.1 agent-workbench/request-7.2 a new agent folder gets skills, sub-agents, rules and settings from explicit sources, and a client part, written by the agent image at its start; every written file is in the manifest of the agent image''s record of the work session'>
	| aWorkbench aSources aRequest aWorkSession aDirectory aManifest aSettings |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aSources := (aWorkbench layout root fileSystem / 'sources')
			ensureCreateDirectory.
	(aSources / 'gt-examples' / 'SKILL.md') ensureCreateFile
		writeStreamDo: [ :aStream | aStream nextPutAll: '# Run the examples' ].
	(aSources / 'gt-examples' / 'reference.md') ensureCreateFile
		writeStreamDo: [ :aStream | aStream nextPutAll: 'examplesInClassesRun' ].
	(aSources / 'reviewer.md') ensureCreateFile
		writeStreamDo: [ :aStream | aStream nextPutAll: '# Reviewer' ].
	(aSources / 'no-saves.md') ensureCreateFile
		writeStreamDo: [ :aStream | aStream nextPutAll: 'Never save the image.' ].
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest draftSpec configurationParts
		add: (GtLSkillsPart sources: {(aSources / 'gt-examples') fullName});
		add: (GtLSubAgentsPart sources: {(aSources / 'reviewer.md') fullName});
		add: (GtLRulesPart sources: {(aSources / 'no-saves.md') fullName});
		add: (GtLSettingsPart
				settings: (OrderedDictionary new
						at: 'includeCoAuthoredBy' put: false;
						yourself));
		add: GtLExampleClientPart new.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	aDirectory := aWorkSession agentFolder directory.
	self
		assert: (aDirectory / '.claude' / 'skills' / 'gt-examples' / 'SKILL.md') contents
		equals: '# Run the examples'.
	self
		assert: (aDirectory / '.claude' / 'skills' / 'gt-examples' / 'reference.md') exists.
	self assert: (aDirectory / '.claude' / 'agents' / 'reviewer.md') exists.
	self assert: (aDirectory / '.claude' / 'rules' / 'no-saves.md') exists.
	self assert: (aDirectory / '.claude' / 'client-scope.md') exists.
	aSettings := NeoJSONReader
			fromString: (aDirectory / '.claude' / 'settings.json') contents.
	self assert: (aSettings at: 'includeCoAuthoredBy') equals: false.
	self assert: (aSettings includesKey: 'hooks').
	aManifest := aWorkSession configurationRecord ownedFiles.
	self
		assert: (#('.claude/skills/gt-examples/SKILL.md' '.claude/skills/gt-examples/reference.md' '.claude/agents/reviewer.md' '.claude/rules/no-saves.md' '.claude/client-scope.md' 'CLAUDE.md')
				allSatisfy: [ :each | aManifest includesKey: each ]).
	self
		assert: ((GtLWorkSessionSpec fromDictionary: aWorkSession spec asDictionary)
				configurationParts collect: [ :each | each label ]) asArray
		equals: (aWorkSession spec configurationParts collect: [ :each | each label ])
				asArray.
	^ aWorkSession agentFolder
]

{ #category : 'examples' }
GtLWorkSessionAgentFolderExamples >> refreshCancelledAfterTheRenderLeavesTheFolderToTheNextStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.2 agent-workbench/request-9.18 Refresh configuration cancelled after its render leaves the agent folder as it was; the next start of the agent image writes what was rendered'>
	| anExamples aWorkbench aSkill aRequest aWorkSession anAction aPlan aFile |
	anExamples := GtLWorkbenchExamples new.
	aWorkbench := anExamples memoryWorkbench.
	aSkill := self skillSourceIn: aWorkbench.
	aRequest := anExamples requestIn: aWorkbench.
	aRequest skillSources: {aSkill fullName}.
	aWorkSession := self runningWorkSessionAnsweringRefreshesOf: aRequest.
	(aSkill / 'SKILL.md') ensureDelete
		writeStreamDo: [ :aStream | aStream nextPutAll: '# Run the examples, then commit' ].
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	aWorkSession announcer
		when: GtLWorkSessionChanged
		do: [ :anAnnouncement | 
			(aPlan currentStep notNil
				and: [ aPlan currentStep label = 'Ask the agent image what it would write' ])
				ifTrue: [ aPlan cancel ] ]
		for: self.
	[ anAction confirm: aPlan ]
		ensure: [ aWorkSession announcer unsubscribe: self ].
	self assert: aPlan isCancelled description: [ aPlan summary ].
	aFile := aWorkSession agentFolder directory / '.claude' / 'skills'
			/ 'gt-examples' / 'SKILL.md'.
	self assert: aFile contents equals: '# Run the examples'.
	GtLWorkbenchAgentImageConfigurationExamples new restartImageOf: aWorkSession.
	self assert: aFile contents equals: '# Run the examples, then commit'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkSessionAgentFolderExamples >> refreshConfigurationCallsAMergedFileMerged [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.2 agent-workbench/request-7.2 Refresh configuration never calls the settings file the agent image merged into "edited by the user" and does not rewrite it: a settings part''s keys are keys the agent image owns, as it wrote them, next to the merged hooks'>
	| anExamples aWorkbench aRequest aWorkSession anAction aPlan anEntry |
	anExamples := GtLWorkbenchExamples new.
	aWorkbench := anExamples memoryWorkbench.
	aRequest := anExamples requestIn: aWorkbench.
	aRequest draftSpec configurationParts
		add: (GtLSettingsPart
				settings: (OrderedDictionary new
						at: 'includeCoAuthoredBy' put: false;
						yourself)).
	aWorkSession := self runningWorkSessionAnsweringRefreshesOf: aRequest.
	anEntry := (aWorkSession spec agentKind
			settingsFileEntriesFor: aWorkSession spec)
			detect: [ :each | each keyText = 'includeCoAuthoredBy' ].
	self assert: anEntry file equals: GtLClaudeSettingsEntry projectFile.
	self
		assert: ((aWorkSession settingsRecordOf: anEntry) stateOfSettingsEntry: anEntry)
		equals: 'as the agent image wrote it'.
	self
		assert: ((GtLAtomicFile
				on: aWorkSession agentFolder directory / '.claude' / 'settings.json')
				readJson includesKey: 'hooks').
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self
		assert: aPlan steps second message
		equals: 'the agent image''s files and keys are as its writer wants them'.
	^ aPlan
]

{ #category : 'examples' }
GtLWorkSessionAgentFolderExamples >> refreshConfigurationUpdatesOnlyStaleFiles [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.2 agent-workbench/request-7.2 agent-workbench/request-9.18 Refresh configuration renders a skill whose source changed, and the agent image writes it again, which its dry run says first; a file the user edited is kept'>
	| aWorkbench aSkill aRequest aWorkSession aDirectory anAction aPlan |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aSkill := self skillSourceIn: aWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest skillSources: {aSkill fullName}.
	aWorkSession := self runningWorkSessionAnsweringRefreshesOf: aRequest.
	aDirectory := aWorkSession agentFolder directory.
	aDirectory / 'CLAUDE.md'
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: String lf , '## My notes' , String lf , 'Keep this.' ].
	(aSkill / 'SKILL.md') ensureDelete
		writeStreamDo: [ :aStream | aStream nextPutAll: '# Run the examples, then commit' ].
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self assert: (aPlan steps first message beginsWith: 'rendered: ').
	self
		assert: (aPlan steps second message
				includesSubstring: '.claude/skills/gt-examples/SKILL.md').
	self assert: (aPlan steps second message includesSubstring: 'CLAUDE.md') not.
	self
		assert: (aDirectory / '.claude' / 'skills' / 'gt-examples' / 'SKILL.md') contents
		equals: '# Run the examples, then commit'.
	self
		assert: ((aDirectory / 'CLAUDE.md') contents includesSubstring: 'Keep this.').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkSessionAgentFolderExamples >> refreshConfigurationWithNothingChangedChangesNothing [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 agent-workbench/request-9.18 Refresh configuration of a running work session with nothing changed renders the same configuration, which it says, and the agent image finds its files and keys as its writer wants them'>
	| aWorkSession anAction aPlan |
	aWorkSession := self
			runningWorkSessionAnsweringRefreshesOf: GtLWorkbenchExamples new request.
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	self
		assert: (aPlan steps collect: [ :each | each label ]) asArray
		equals: #('Render the agent configuration' 'Ask the agent image what it would write' 'Rewrite in the agent image').
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self assert: (aPlan stepRuns first message beginsWith: 'unchanged: ').
	self
		assert: aPlan steps second message
		equals: 'the agent image''s files and keys are as its writer wants them'.
	^ aPlan
]

{ #category : 'fixtures' }
GtLWorkSessionAgentFolderExamples >> runningWorkSessionAnsweringRefreshesOf: aRequest [
	"A work session created from aRequest whose agent image runs in process and answers Refresh configuration as a real one does; its start is the first of its VM session, so a restart (GtLWorkbenchAgentImageConfigurationExamples>>#restartImageOf:) is another VM session."

	| anExamples aWorkSession aRun |
	anExamples := GtLWorkbenchAgentImageConfigurationExamples new.
	aWorkSession := (aRequest workbench create: aRequest) workSession.
	aRun := anExamples
			startImageOf: aWorkSession
			failingOn: #()
			vmSession: 'vm-session-1'.
	anExamples answerRefreshesOf: aWorkSession by: aRun.
	^ aWorkSession
]

{ #category : 'agents' }
GtLWorkSessionAgentFolderExamples >> sharedAgentFolderMerged [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.8 agent-workbench/client-6.1 an existing agent folder: user files kept, settings merged, manifest written'>
	| aWorkbench aFolder aRequest aWorkSession theSettings |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFolder := (aWorkbench layout root parent / 'Claude-8082')
			ensureCreateDirectory.
	aFolder / 'CLAUDE.md'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'My own instructions' ].
	(aFolder / '.claude') ensureCreateDirectory.
	aFolder / '.claude' / 'settings.json'
		writeStreamDo: [ :aStream | aStream nextPutAll: '{"permissions":{"allow":["Bash(ls)"]}}' ].
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			title: 'Reuse my folder';
			agentFolderPolicy: (GtLExistingAgentFolderPolicy new path: aFolder fullName);
			yourself.
	self assert: aRequest validate isEmpty.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	self assert: (aFolder / 'CLAUDE.md') contents equals: 'My own instructions'.
	theSettings := (GtLAtomicFile on: aFolder / '.claude' / 'settings.json')
			readJson.
	self assert: (theSettings at: 'permissions') notNil.
	self assert: ((theSettings at: 'hooks') keys includes: 'Stop').
	self assert: aWorkSession agentFolder isCreatedByWorkbench not.
	self
		assert: aWorkSession agentFolder configurationOwner
		equals: aWorkSession spec configurationDigest.
	^ aWorkSession agentFolder
]

{ #category : 'fixtures' }
GtLWorkSessionAgentFolderExamples >> skillSourceIn: aWorkbench [
	| aSkill |
	aSkill := aWorkbench layout root fileSystem / 'sources' / 'gt-examples'.
	(aSkill / 'SKILL.md') ensureCreateFile
		writeStreamDo: [ :aStream | aStream nextPutAll: '# Run the examples' ].
	^ aSkill
]

{ #category : 'agents' }
GtLWorkSessionAgentFolderExamples >> trustKeepsOtherKeys [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.3 agent-workbench/request-1.15 trust: only projects[folder].hasTrustDialogAccepted changes; order and other keys kept'>
	| aFile aTrustFile aFolder theKeys |
	aFile := FileSystem memory / '.claude.json'.
	aFile
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '{"numStartups":7,"projects":{"/other":{"allowedTools":[],"hasTrustDialogAccepted":true}},"zLast":{"a":1.5}}' ].
	aFolder := FileSystem memory / 'workbench' / 'agents' / 'a'.
	aTrustFile := GtLClaudeTrustFile on: aFile.
	self assert: (aTrustFile trust: aFolder) equals: 'trusted'.
	self assert: (aTrustFile trust: aFolder) equals: 'already trusted'.
	theKeys := (GtLAtomicFile on: aFile) readJson keys asArray.
	self assert: theKeys equals: #('numStartups' 'projects' 'zLast').
	self assert: (aTrustFile isTrusted: aFolder).
	self assert: (aTrustFile untrust: aFolder) equals: 'trust removed'.
	self assert: aTrustFile projects keys asArray equals: #('/other').
	self
		assert: ((GtLAtomicFile on: aFile) readJson at: 'zLast')
		equals: (OrderedDictionary new
				at: 'a' put: 1.5;
				yourself).
	^ aTrustFile
]
