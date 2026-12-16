"
I am the examples of the agent folder of a work session: what a new folder gets, a shared folder merged, the trust entry, and Refresh configuration that rewrites only stale workbench files and keeps its manifest true.
"
Class {
	#name : 'GtLWorkbenchAgentFolderExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples - agent folder' }
GtLWorkbenchAgentFolderExamples >> memoryWorkbenchKeepsItsManagerAgentFolderInMemory [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-2.5 agent-workbench/rule-3 a workbench on a memory file system keeps its default manager agent folder on that file system, under its environment''s home, so an example that forgets to set it never writes into the real home'>
	| aWorkbench aFolder |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench settings managerAgentFolder isNil.
	aFolder := aWorkbench managerAgentFolder.
	self assert: aFolder fileSystem == aWorkbench layout root fileSystem.
	self
		assert: aFolder path
		equals: (aWorkbench environment agentHome / 'gt' / 'Claude-manager') path.
	self assert: aWorkbench managerAgent folder fileSystem == aWorkbench layout root fileSystem.
	^ aFolder
]

{ #category : 'examples - agent folder' }
GtLWorkbenchAgentFolderExamples >> newAgentFolderGetsSkillsSubAgentsRulesSettingsAndAClientPart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.1 agent-workbench/request-7.2 a new agent folder gets skills, sub-agents, rules and settings from explicit sources, and a client part; every written file is in the folder''s manifest'>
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
	aManifest := aWorkSession agentFolder ownedFiles.
	self
		assert: (#('.claude/skills/gt-examples/SKILL.md' '.claude/skills/gt-examples/reference.md' '.claude/agents/reviewer.md' '.claude/rules/no-saves.md' '.claude/client-scope.md' 'CLAUDE.md')
				allSatisfy: [ :each | aManifest includesKey: each ]).
	self
		assert: ((GtLWorkSessionSpec fromDictionary: aWorkSession spec asDictionary)
				configurationParts collect: [ :each | each label ]) asArray
		equals: (aWorkSession spec configurationParts collect: [ :each | each label ])
				asArray.
	^ aWorkSession
]

{ #category : 'examples - agent folder' }
GtLWorkbenchAgentFolderExamples >> refreshCancelledAfterAnUpdateKeepsTheManifestTrue [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.2 Refresh configuration cancelled right after an Update step leaves the manifest on disk matching the file it wrote, so a restarted manager still calls that file the workbench''s own and current'>
	| anExamples aWorkbench aSkill aRequest aWorkSession anAction aPlan aRestarted theStates |
	anExamples := GtLWorkbenchExamples new.
	aWorkbench := anExamples memoryWorkbench.
	aSkill := aWorkbench layout root fileSystem / 'sources' / 'gt-examples'.
	(aSkill / 'SKILL.md') ensureCreateFile
		writeStreamDo: [ :aStream | aStream nextPutAll: '# Run the examples' ].
	aRequest := anExamples requestIn: aWorkbench.
	aRequest skillSources: {aSkill fullName}.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	(aSkill / 'SKILL.md') ensureDelete
		writeStreamDo: [ :aStream | aStream nextPutAll: '# Run the examples, then commit' ].
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	aWorkSession announcer
		when: GtLWorkSessionChanged
		do: [ :anAnnouncement | 
			(aPlan currentStep notNil and: [ aPlan currentStep label beginsWith: 'Update ' ])
				ifTrue: [ aPlan cancel ] ]
		for: self.
	[ anAction confirm: aPlan ]
		ensure: [ aWorkSession announcer unsubscribe: self ].
	self assert: aPlan isCancelled description: [ aPlan summary ].
	self
		assert: (aWorkSession agentFolder directory / '.claude' / 'skills' / 'gt-examples'
				/ 'SKILL.md') contents
		equals: '# Run the examples, then commit'.
	aRestarted := GtLWorkbenchJournalExamples new restartedManagerOf: aWorkSession.
	theStates := (GtLAgentFolderRefresh workSession: aRestarted) files
			collect: [ :each | each path -> each state ].
	self
		assert: (theStates detect: [ :each | each key = '.claude/skills/gt-examples/SKILL.md' ])
				value
		equals: #current.
	^ aRestarted
]

{ #category : 'examples - agent folder' }
GtLWorkbenchAgentFolderExamples >> refreshConfigurationCallsAMergedFileMerged [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.2 agent-workbench/request-7.2 Refresh configuration never calls the settings file the workbench merged into "edited by the user" and does not rewrite it: a settings part''s keys are keys the workbench owns, as it wrote them, next to the merged hooks'>
	| anExamples aWorkbench aRequest aWorkSession aPlan anEntry |
	anExamples := GtLWorkbenchExamples new.
	aWorkbench := anExamples memoryWorkbench.
	aRequest := anExamples requestIn: aWorkbench.
	aRequest draftSpec configurationParts
		add: (GtLSettingsPart
				settings: (OrderedDictionary new
						at: 'includeCoAuthoredBy' put: false;
						yourself)).
	aWorkSession := (aWorkbench create: aRequest) workSession.
	anEntry := (aWorkSession spec agentKind
			settingsFileEntriesFor: aWorkSession spec)
			detect: [ :each | each keyText = 'includeCoAuthoredBy' ].
	self assert: anEntry file equals: GtLClaudeSettingsEntry projectFile.
	self
		assert: (aWorkSession agentFolder stateOfSettingsEntry: anEntry)
		equals: 'as the workbench wrote it'.
	self
		assert: ((GtLAtomicFile
				on: aWorkSession agentFolder directory / '.claude' / 'settings.json')
				readJson includesKey: 'hooks').
	aPlan := (GtLWorkbenchExamples new refreshActionOf: aWorkSession) plan.
	self
		assert: (aPlan steps collect: [ :each | each planText ]) asArray first
		equals: 'Nothing is stale: CLAUDE.md (current)'.
	self
		assert: (aPlan steps
				anySatisfy: [ :each | each planText includesSubstring: 'editedByTheUser' ])
				not.
	^ aPlan
]

{ #category : 'examples - agent folder' }
GtLWorkbenchAgentFolderExamples >> refreshConfigurationUpdatesOnlyStaleWorkbenchFiles [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.2 agent-workbench/request-7.2 Refresh configuration shows the stale workbench-owned files with their diff in its plan, backs up what it overwrites next to the agent folder, where the backup survives Delete, and keeps the files the user edited'>
	| aWorkbench aSkill aRequest aWorkSession aDirectory anAction aPlan theTexts aBackup aDelete |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aSkill := aWorkbench layout root fileSystem / 'sources' / 'gt-examples'.
	(aSkill / 'SKILL.md') ensureCreateFile
		writeStreamDo: [ :aStream | aStream nextPutAll: '# Run the examples' ].
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest skillSources: {aSkill fullName}.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	aDirectory := aWorkSession agentFolder directory.
	aDirectory / 'CLAUDE.md'
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: String lf , '## My notes' , String lf , 'Keep this.' ].
	(aSkill / 'SKILL.md') ensureDelete
		writeStreamDo: [ :aStream | aStream nextPutAll: '# Run the examples, then commit' ].
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	self assert: anAction needsConfirmation not.
	aPlan := anAction plan.
	theTexts := aPlan steps collect: [ :each | each planText ].
	self
		assert: (theTexts collect: [ :each | each copyUpTo: $: ]) asArray
		equals: #('Update .claude/skills/gt-examples/SKILL.md' 'Save the manifest').
	self
		assert: (theTexts first
				includesSubstring: '- # Run the examples | + # Run the examples, then commit').
	self assert: (theTexts last includesSubstring: 'CLAUDE.md (editedByTheUser)').
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self
		assert: (aDirectory / '.claude' / 'skills' / 'gt-examples' / 'SKILL.md') contents
		equals: '# Run the examples, then commit'.
	self
		assert: ((aDirectory / 'CLAUDE.md') contents includesSubstring: 'Keep this.').
	self
		assert: aWorkSession agentFolder backupsDirectory parent
		equals: aDirectory parent.
	aBackup := aWorkSession agentFolder backupsDirectory children anyOne
			/ '.claude' / 'skills' / 'gt-examples' / 'SKILL.md'.
	self assert: aBackup contents equals: '# Run the examples'.
	self
		assert: ((GtLAgentFolderRefresh workSession: aWorkSession) files
				collect: [ :each | each state ]) asSet
		equals: #(#current #editedByTheUser) asSet.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aDelete := aWorkSession delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: (aWorkbench workSessions includes: aWorkSession) not.
	self assert: aDirectory exists.
	self assert: aBackup contents equals: '# Run the examples'.
	^ aWorkSession
]

{ #category : 'examples - agent folder' }
GtLWorkbenchAgentFolderExamples >> refreshConfigurationWithNothingStaleRunsAtOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 Refresh configuration with nothing stale is one step, "Nothing is stale", and needs no confirmation'>
	| aWorkSession anAction |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	self
		assert: (anAction plan steps collect: [ :each | each label ]) asArray
		equals: #('Nothing is stale').
	self assert: anAction plan needsConfirmation not.
	self assert: anAction needsConfirmation not.
	^ anAction
]

{ #category : 'agents' }
GtLWorkbenchAgentFolderExamples >> sharedAgentFolderMerged [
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

{ #category : 'agents' }
GtLWorkbenchAgentFolderExamples >> trustKeepsOtherKeys [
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
