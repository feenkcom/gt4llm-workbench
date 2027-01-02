"
I show work sessions that start their agent in one agent folder: a shared folder `<root>/agents-shared/<name>` ({{gtClass:GtLSharedAgentFolderPolicy}}) or an existing folder, on memory file systems and fakes; no real agent runs.

My examples cover:
- one folder configuration, the run choices each work session's own: other models and run modes share a folder, other instructions, another MCP delivery into the folder or other Codex hooks are refused ({{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#twoWorkSessionsShareAFolderWithOtherModelsAndRunModes}}, {{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#anExistingFolderTakesAnotherModelButNotOtherInstructions}}, {{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#theFolderConfigurationHoldsWhatIsWrittenIntoTheFolder}})
- written once: the second work session writes nothing the first wrote, and a start keeps the render while Refresh configuration writes it again ({{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#theSecondWorkSessionWritesNothingTheFirstWrote}}, {{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#aStartKeepsTheSharedFolderAndRefreshConfigurationWritesIt}})
- Codex: each run passes its own MCP servers on its command line, a launch is refused until the other run in the folder and Codex home told its id, and the hooks file of another work session makes no launch render again ({{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#codexWorkSessionsInASharedFolderPassTheirServersOnTheCommandLine}}, {{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#aCodexLaunchIsRefusedUntilTheOtherRunInTheFolderToldItsId}}, {{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#aCodexHooksFileOfAnotherWorkSessionMakesNoLaunchThroughAcpRenderAgain}})
- the notes of another Claude folder or Codex home than the other users' ({{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#anotherClaudeFolderThanTheOtherUsersIsANote}}, {{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#anotherCodexHomeThanTheOtherUsersIsANote}})
- Delete, which never deletes a folder under agents-shared, removes a trust entry only where the workbench added it, and the refusal of a new folder name whose Claude project holds transcripts ({{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#deleteNeverDeletesASharedFolder}}, {{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#deleteKeepsAFolderOfAgentsSharedAlsoChosenByItsPath}}, {{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#deleteRemovesOnlyTheTrustEntriesTheWorkbenchAddedPerClaudeFolder}}, {{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#aNewFolderNameWhoseClaudeProjectHoldsConversationsIsRefused}})
- folders named by their real path and shared names by the rule of new folder names, and a work session without an agent folder beside one with it ({{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#anAgentFolderNamedThroughALinkIsStoredByItsRealPath}}, {{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#sharedFolderNamesFollowTheRuleOfNewFolderNames}}, {{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#aWorkSessionWithoutAnAgentBesideOneWithAnAgentHasASummary}})
- names with .., links to agents-shared and to a Claude folder, and the handing on of the folder's configuration owner at Delete ({{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#aSharedFolderNameWithDotDotIsRefusedBeforeAnyPathIsResolved}}, {{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#aSharedFolderAndAClaudeFolderReachedThroughLinksHaveOneRealPath}}, {{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#aDeleteOfTheConfiguringWorkSessionPassesTheFolderOnAndTheLastLeavesNoEmptyClaudeFolder}})
- the manifest's record of the folder configuration, with digests in place of values, and refusals that name only the parts that differ ({{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#theFolderKeepsDigestsAndARefusalNamesOnlyThePartsThatDiffer}})
- the setting Default shared agent folder, the form's folders in use and launchWorkSession's sharedAgentFolder ({{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#theDefaultSharedAgentFolderSettingPreselectsTheFolder}}, {{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#theDefaultSharedAgentFolderIsTakenOnlyWhenItFits}}, {{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#aRequestWhoseProfileDoesNotFitTheDefaultSharedAgentFolderGetsANewFolder}}, {{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#aPlanOfARefusedRequestIsRefusedAtOnce}}, {{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#theFormListsTheFoldersInUseAndAClickSharesOne}}, {{gtMethod:GtLWorkbenchSharedAgentFolderExamples>>#launchWorkSessionTakesASharedAgentFolder}})

The example below shows two work sessions in one shared folder, with other models and run modes.

{{gtExample:GtLWorkbenchSharedAgentFolderExamples>>#twoWorkSessionsShareAFolderWithOtherModelsAndRunModes|codeExpanded=false|previewExpanded=true}}
"
Class {
	#name : 'GtLWorkbenchSharedAgentFolderExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> aCodexHooksFileOfAnotherWorkSessionMakesNoLaunchThroughAcpRenderAgain [
	<gtExample>
	<return: #GtLWorkSession>
	<gtLRequirement: 'agent-workbench/request-9.19 agent-workbench/request-1.8 a Codex launch through ACP renders the configuration again only for a hooks file its own work session''s record owns: the hooks file of another work session on a shared folder, whose Terminal run needs it, stays and makes no launch render again'>
	| aWorkbench aFirst aSecond aKind |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings at: #codexWritesHooks put: true.
	aFirst := self
			createdWorkSessionOf: (self codexRequestIn: aWorkbench titled: 'Port the parser').
	aFirst agent currentConversation conversationId: '019a-0001'.
	self assert: (aFirst agentFolder directory / '.codex' / 'hooks.json') exists.
	aSecond := self
			createdWorkSessionOf: (self codexRequestIn: aWorkbench titled: 'Review the parser').
	aKind := aSecond spec agentKind.
	self assert: (aKind configurationIsStaleFor: GtLAcpRunMode new in: aSecond) not.
	self
		assert: (aFirst spec agentKind configurationIsStaleFor: GtLAcpRunMode new in: aFirst)
				not.
	self assert: (aKind configurationIsStaleFor: aSecond runMode in: aSecond) not.
	^ aSecond
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> aCodexLaunchIsRefusedUntilTheOtherRunInTheFolderToldItsId [
	<gtExample>
	<return: #GtLWorkSession>
	<gtLRequirement: 'agent-workbench/request-1.8 agent-workbench/request-12.1 Codex in a Terminal takes the id of a new conversation from the session it started in the agent folder: while another work session''s live Codex run in the folder and the same Codex home has not told its id, a launch of a new conversation there fails at Prepare launch with why, and runs once the other has; a launch through ACP, one that resumes a known id, one with another Codex home and one beside a run that ended are not refused'>
	| aWorkbench aFirst anOperation aSecond aKind aRequest aHome |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFirst := self
			createdWorkSessionOf: (self codexRequestIn: aWorkbench titled: 'Port the parser').
	self assert: aFirst agent currentConversation conversationId isNil.
	anOperation := aWorkbench
			create: (self codexRequestIn: aWorkbench titled: 'Review the parser').
	self assert: anOperation isDone not.
	self
		assert: anOperation summary asString
		equals: 'Create failed at Prepare launch: ' , aFirst titleAndName
				, '''s Codex run in this agent folder has not told its conversation id yet: launch this agent once it has, so that neither takes the other''s conversation'.
	aSecond := anOperation workSession.
	self assert: aSecond agent currentRun isNil.
	aKind := aSecond spec agentKind.
	self
		assert: (aKind
				launchRefusalIn: aSecond runMode
				continuing: false
				for: aSecond) notNil.
	self
		assert: (aKind
				launchRefusalIn: GtLAcpRunMode new
				continuing: false
				for: aSecond) isNil.
	aHome := (aWorkbench agentHome / '.codex-review') ensureCreateDirectory.
	aRequest := self codexRequestIn: aWorkbench titled: 'Try the lexer'.
	aRequest codexHome: aHome fullName.
	self assert: (self createdWorkSessionOf: aRequest) agent isRunAlive.
	aFirst agent currentConversation conversationId: '019a-0001'.
	anOperation := aSecond
			launch: (GtLAgentLaunch newConversationWith: 'Review the parser').
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aSecond agent isRunAlive.
	aFirst agent currentConversation conversationId: nil.
	aSecond agent currentConversation conversationId: '019a-0002'.
	self
		assert: (aKind
				launchRefusalIn: aSecond runMode
				continuing: true
				for: aSecond) isNil.
	self
		assert: (aKind
				launchRefusalIn: aSecond runMode
				continuing: false
				for: aSecond) notNil.
	self assert: aFirst stopAgent isDone.
	self
		assert: (aKind
				launchRefusalIn: aSecond runMode
				continuing: false
				for: aSecond) isNil.
	^ aSecond
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> aDeleteOfTheConfiguringWorkSessionPassesTheFolderOnAndTheLastLeavesNoEmptyClaudeFolder [
	<gtExample>
	<return: #GtLWorkbench>
	<gtLRequirement: 'agent-workbench/request-1.8 agent-workbench/rule-14 at the Delete of the work session that configured a shared folder, a work session that stays on it is named as the one that configured it, while the Delete of another user keeps the one that configured it, so that no refusal names a deleted work session; the last Delete leaves no empty .claude or .codex folder in the kept shared folder'>
	| aWorkbench aFirst aSecond aThird aFolder aDelete aRequest theTexts |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFirst := self
			createdWorkSessionOf: (self claudeRequestIn: aWorkbench titled: 'Port the parser').
	aSecond := self
			createdWorkSessionOf: (self claudeRequestIn: aWorkbench titled: 'Review the parser').
	aThird := self
			createdWorkSessionOf: (self claudeRequestIn: aWorkbench titled: 'Test the parser').
	aFolder := aFirst agentFolder directory.
	self
		assert: (GtLAgentFolder directory: aFolder) configurationOwnerName
		equals: aFirst name.
	self assert: aThird stopAgent isDone.
	self assert: aThird stopImage isDone.
	aDelete := aThird delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self
		assert: ((aDelete steps detect: [ :each | each label = 'Agent folder' ]) message
				includesSubstring: 'named as the one') not
		description: [ aDelete summary ].
	self
		assert: (GtLAgentFolder directory: aFolder) configurationOwnerName
		equals: aFirst name.
	self assert: aFirst stopAgent isDone.
	self assert: aFirst stopImage isDone.
	aDelete := aFirst delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self
		assert: (GtLAgentFolder directory: aFolder) configurationOwnerName
		equals: aSecond name.
	aRequest := (self claudeRequestIn: aWorkbench titled: 'Try the lexer')
			instructions: 'Only the lexer.';
			yourself.
	theTexts := (aRequest validate collect: [ :each | each text ]) asArray.
	self
		assert: (theTexts first includesSubstring: 'was configured by ' , aSecond titleAndName)
		description: [ theTexts first ].
	self
		assert: (theTexts first includesSubstring: aFirst name) not
		description: [ theTexts first ].
	self assert: aSecond stopAgent isDone.
	self assert: aSecond stopImage isDone.
	aDelete := aSecond delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: aFolder exists.
	self assert: (aFolder / '.claude') exists not.
	self assert: (aFolder / '.codex') exists not.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> aNewFolderNameWhoseClaudeProjectHoldsConversationsIsRefused [
	<gtExample>
	<return: #GtLWorkSessionRequest>
	<gtLRequirement: 'agent-workbench/request-1.8 a new agent folder of its own would continue with the conversations and the memory Claude Code keeps for a folder of that path: a folder name whose Claude project holds transcripts, of a folder deleted with Delete with agent folder, is refused with where they are'>
	| aWorkbench aRequest aProject |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest folderName: 'fix-the-parser'.
	self assert: aRequest validate isEmpty.
	aProject := (GtLClaudeFolder
			on: (aRequest claudeAgentKind claudeFolderFor: aRequest spec in: aWorkbench))
			projectsDirectory
			/ (GtLClaudeFolder slugOf: aWorkbench layout agentsDirectory / 'fix-the-parser').
	(aProject / '019a-0001.jsonl') ensureCreateFile
		writeStreamDo: [ :aStream | aStream nextPutAll: '{}' ].
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: {'Claude Code keeps 1 conversation of an earlier agent folder agents/fix-the-parser in '
					, aProject fullName
					, ': a new agent folder of that name would continue with it and its memory; choose another name, or Existing folder to continue there'}.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> aPlanOfARefusedRequestIsRefusedAtOnce [
	<gtExample>
	<return: #GtLWorkSessionCreatePlan>
	<gtLRequirement: 'agent-workbench/request-1.8 the Create plan of a request that validate refuses is refused at once with the reason Create gives, as launchWorkSession refuses it: it offers no Run, and a Run of it creates nothing'>
	| aWorkbench aRequest aPlan |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			useSharedAgentFolder: '../x';
			yourself.
	self assert: aRequest validate notEmpty.
	aPlan := aRequest createPlan.
	self assert: aPlan operation isRefused.
	self
		assert: aPlan operation summary
		equals: 'Create refused: ' , aRequest validate first text.
	self
		assert: (aPlan gtRunActionFor: GtPhlowAction noAction) class
		equals: GtPhlowNoAction.
	self assert: aPlan run isRefused.
	self assert: aWorkbench workSessions isEmpty.
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> aProfileWithTheAgentFolderInsideTheWorkSessionKeepsItUnderTheSetting [
	<gtExample>
	<return: #GtLWorkSessionRequest>
	<gtLRequirement: 'agent-workbench/request-1.8 the setting Default shared agent folder replaces only a new folder of its own: a profile whose agent runs inside the session folder keeps that'>
	| aWorkbench aTemplate aProfile aRequest |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings at: #defaultSharedAgentFolder put: 'team'.
	aTemplate := (aWorkbench profileNamed: 'Fake installation + Claude') template
			snapshot.
	aTemplate agent folderPolicy: GtLInsideWorkSessionAgentFolderPolicy new.
	aProfile := GtLWorkbenchProfile
			name: 'Inside the session'
			description: 'The agent runs in the session folder.'
			template: aTemplate.
	aRequest := GtLWorkSessionRequest workbench: aWorkbench profile: aProfile.
	self assert: aRequest agentFolderPolicy formChoice equals: #insideWorkSession.
	self assert: aRequest usesTheDefaultAgentFolder not.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> aRequestWhoseProfileDoesNotFitTheDefaultSharedAgentFolderGetsANewFolder [
	<gtExample>
	<return: #GtLWorkSessionRequest>
	<gtLRequirement: 'agent-workbench/request-1.8 a request is fitted to the Default shared agent folder when it is made from its profile: after the workbench''s Bedrock region changed, a new request of the same profile, with no edit, gets a new folder of its own with a note that names the sign-in keys that differ; after a plan was made, the Bedrock section''s Load the workbench''s values fits again, and the earlier plan''s Run is refused as stale'>
	| aWorkbench aFolder aFirst aRequest aFitting aPlan anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings at: #defaultSharedAgentFolder put: 'team'.
	aFolder := aWorkbench layout root / 'agents-shared' / 'team'.
	aFirst := self
			createdWorkSessionOf: (GtLWorkbenchExamples new requestIn: aWorkbench).
	self assert: aFirst agentFolder directory equals: aFolder.
	aFitting := GtLWorkbenchExamples new requestIn: aWorkbench.
	aPlan := aFitting createPlan.
	self assert: aFitting agentFolderPolicy formChoice equals: #sharedFolder.
	aWorkbench settings at: #bedrockAwsRegion put: 'us-east-1'.
	self assert: aFitting agentFolderPolicy formChoice equals: #sharedFolder.
	aFitting loadTheWorkbenchBedrockSettings.
	self assert: aFitting agentFolderPolicy formChoice equals: #newFolder.
	anOperation := aPlan run.
	self assert: anOperation isRefused.
	self
		assert: (anOperation summary includesSubstring: aPlan staleReason)
		description: [ anOperation summary ].
	aRequest := GtLWorkSessionRequest
			workbench: aWorkbench
			profile: (aWorkbench profileNamed: 'Fake installation + Claude').
	self assert: aRequest agentFolderPolicy formChoice equals: #newFolder.
	self assert: aRequest validate isEmpty.
	self
		assert: (aRequest notes
				anySatisfy: [ :each | 
					(each
						beginsWith: 'a new agent folder of its own: the Default shared agent folder '
								, aFolder fullName , ' was configured by ' , aFirst titleAndName)
						and: [ each includesSubstring: 'differs in the sign-in keys (' ] ])
		description: [ aRequest notes printString ].
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> aSharedFolderAndAClaudeFolderReachedThroughLinksHaveOneRealPath [
	<gtExample>
	<return: #Array>
	<gtLRequirement: 'agent-workbench/request-1.8 agent-workbench/rule-14 a shared agent folder whose agents-shared is a link is stored by its real path, the path its trust entry and its Claude project take; two work sessions that name one Claude folder or one Codex home, one through a link, keep their trust in one file, so the first Delete keeps the entry for the other; the root is no existing agent folder'>
	| aDirectory aWorkbench aLayout aRealShared aRealClaude aLink aFirst aSecond theFacts aRequest aRealCodex aCodexLink aThird aFourth |
	aDirectory := (FileLocator temp / ('gtl-shared-links-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	[ aWorkbench := GtLWorkbenchAgentImageSourceExamples new
			diskWorkbenchIn: aDirectory.
	aWorkbench lepiterDatabase: LeDatabase new.
	aWorkbench settings
		at: GtLClaudeCodeAgentKind setupTypesSettingKey
		put: #(#bedrock #none).
	aWorkbench addProfile: GtLWorkbenchExamples new fakeProfile.
	aLayout := aWorkbench layout.
	aLayout root ensureCreateDirectory.
	aRealShared := aLayout
			realFileOf: (aDirectory / 'shared') ensureCreateDirectory.
	aDirectory fileSystem store
		gtlSymlink: aRealShared fullName
		at: aLayout sharedAgentsDirectory fullName.
	aRealClaude := aLayout
			realFileOf: (aDirectory / 'home' / 'claude') ensureCreateDirectory.
	aLink := aDirectory / 'home' / 'claude-link'.
	aDirectory fileSystem store gtlSymlink: aRealClaude fullName at: aLink fullName.
	aFirst := self
			createdWorkSessionOf: ((self claudeRequestIn: aWorkbench titled: 'Port the parser')
					claudeFolder: aRealClaude fullName;
					yourself).
	aSecond := self
			createdWorkSessionOf: ((self claudeRequestIn: aWorkbench titled: 'Review the parser')
					claudeFolder: aLink fullName;
					yourself).
	aRealCodex := aLayout
			realFileOf: (aDirectory / 'home' / 'codex') ensureCreateDirectory.
	aCodexLink := aDirectory / 'home' / 'codex-link'.
	aDirectory fileSystem store
		gtlSymlink: aRealCodex fullName
		at: aCodexLink fullName.
	aThird := self
			createdWorkSessionOf: ((self codexRequestIn: aWorkbench titled: 'Port the lexer')
					useSharedAgentFolder: 'crew';
					codexHome: aRealCodex fullName;
					yourself).
	aFourth := self
			createdWorkSessionOf: ((self codexRequestIn: aWorkbench titled: 'Review the lexer')
					useSharedAgentFolder: 'crew';
					codexHome: aCodexLink fullName;
					yourself).
	aRequest := (self claudeRequestIn: aWorkbench titled: 'Try the root')
			useExistingAgentFolder: '/';
			yourself.
	theFacts := {aFirst agentFolder directory = (aRealShared / 'team').
			(aLayout realFileOf: aLayout sharedAgentsDirectory / 'missing' / '..')
				= aRealShared.
			(aFirst spec agentKind trustFileIn: aFirst)
				= (aSecond spec agentKind trustFileIn: aSecond).
			(aThird spec agentKind trustFileIn: aThird)
				= (aFourth spec agentKind trustFileIn: aFourth).
			(GtLWorkSessionDeletion workSession: aFirst withAgentFolder: false)
				trustIntent.
			aRequest validate anySatisfy: [ :each | each text includesSubstring: 'root' ]}.
	aWorkbench workSessions
		do: [ :each | 
			each stopAgent.
			each stopImage ] ] ensure: [ GtLSafeDeletion new deleteTree: aDirectory ].
	self
		assert: theFacts
		equals: {true.
				true.
				true.
				true.
				'keeps the trust entry: ' , aSecond titleAndName , ' uses the folder'.
				true}.
	^ theFacts
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> aSharedFolderNameWithDotDotIsRefusedBeforeAnyPathIsResolved [
	<gtExample>
	<return: #GtLWorkbench>
	<gtLRequirement: 'agent-workbench/request-1.8 agent-workbench/client-13.1 a shared agent folder name with a .. segment (.., ../x, x/.., team/../x) is refused by the rule of folder names before a path is built from it: validate and launchWorkSession say the rule, the form shows no note of a folder; resolving the links of a path takes its . and .. away first, so it cannot climb for ever'>
	| aWorkbench aLayout theTools within |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aLayout := aWorkbench layout.
	theTools := GtLWorkbenchMcpToolsExamples new.
	within := [ :aBlock | 
		aBlock
			valueWithin: 5 seconds
			onTimeout: [ self assert: false description: 'it does not end' ] ].
	self
		assert: (within
				value: [ aLayout realFileOf: aLayout sharedAgentsDirectory / 'x' / '..' / '..' ])
		equals: aLayout root.
	self
		assert: (within
				value: [ aLayout realFileOf: aLayout sharedAgentsDirectory / '..' / 'x' ])
		equals: aLayout root / 'x'.
	#('..' '../x' 'x/..' 'team/../x')
		do: [ :aName | 
			| aRequest anAnswer |
			aRequest := self claudeRequestIn: aWorkbench titled: 'Port the parser'.
			within value: [ aRequest useSharedAgentFolder: aName ].
			self assert: (within value: [ aRequest agentFolderNoteText ]) isEmpty.
			self
				assert: ((within value: [ aRequest validate ]) collect: [ :each | each text ]) asArray
				equals: {'no shared agent folder ' , aName printString , ': ' , aName printString
							, ' may only have lower-case letters a-z, digits and -'}.
			anAnswer := within
					value: [ theTools
							jsonOf: (theTools
									call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
									with: {'prompt' -> 'Reply with the word READY and nothing else.'.
											'sharedAgentFolder' -> aName} asDictionary) ].
			self
				assert: ((anAnswer at: 'errorMessage' ifAbsent: [ '' ])
						includesSubstring: 'may only have lower-case letters a-z, digits and -')
				description: [ aName , ': ' , anAnswer printString ] ].
	self assert: aWorkbench workSessions isEmpty.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> aStartKeepsTheRenderOfAnExistingFolder [
	<gtExample>
	<return: #GtLWorkSession>
	<gtLRequirement: 'agent-workbench/request-1.8 agent-workbench/request-9.18 an existing folder is written once, as a shared one: a later start of the image keeps the render it has, so a skill changed since does not reach the folder'>
	| aWorkbench aSkill aFolder aRequest aWorkSession aFile aStart anImages |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aSkill := GtLWorkSessionAgentFolderExamples new skillSourceIn: aWorkbench.
	aFolder := (aWorkbench layout root parent / 'parser') ensureCreateDirectory.
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			title: 'Port the parser';
			yourself.
	aRequest useExistingAgentFolder: aFolder fullName.
	aRequest skillSources: {aSkill fullName}.
	aWorkSession := GtLWorkSessionAgentFolderExamples new
			runningWorkSessionAnsweringRefreshesOf: aRequest.
	aFile := aFolder / '.claude' / 'skills' / 'gt-examples' / 'SKILL.md'.
	self assert: aFile contents equals: '# Run the examples'.
	(aSkill / 'SKILL.md') ensureDelete
		writeStreamDo: [ :aStream | aStream nextPutAll: '# Run the examples, then commit' ].
	self assert: aWorkSession stopImage isDone.
	aStart := aWorkSession startImage.
	self assert: aStart isDone description: [ aStart summary ].
	self
		assert: ((aStart steps detect: [ :each | each label = 'Render the agent configuration' ])
				message beginsWith: 'kept the render of').
	anImages := GtLWorkbenchAgentImageConfigurationExamples new.
	anImages restartImageOf: aWorkSession.
	self assert: aFile contents equals: '# Run the examples'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> aStartKeepsTheSharedFolderAndRefreshConfigurationWritesIt [
	<gtExample>
	<return: #GtLWorkSession>
	<gtLRequirement: 'agent-workbench/request-1.8 agent-workbench/request-9.18 a shared or existing folder is written once: a later start of the image keeps the render it has, the same digest, so a skill changed since does not reach the folder; Refresh configuration renders again and writes it'>
	| aWorkbench aSkill aRequest aWorkSession aFile aDigest aStart anImages aRun anAction aPlan |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aSkill := GtLWorkSessionAgentFolderExamples new skillSourceIn: aWorkbench.
	aRequest := self claudeRequestIn: aWorkbench titled: 'Port the parser'.
	aRequest skillSources: {aSkill fullName}.
	aWorkSession := GtLWorkSessionAgentFolderExamples new
			runningWorkSessionAnsweringRefreshesOf: aRequest.
	aFile := aWorkSession agentFolder directory / '.claude' / 'skills'
			/ 'gt-examples' / 'SKILL.md'.
	self assert: aFile contents equals: '# Run the examples'.
	(aSkill / 'SKILL.md') ensureDelete
		writeStreamDo: [ :aStream | aStream nextPutAll: '# Run the examples, then commit' ].
	aDigest := (GtLRenderedAgentConfiguration
			readFromDirectory: aWorkSession directory) digest.
	self assert: aWorkSession stopImage isDone.
	aStart := aWorkSession startImage.
	self assert: aStart isDone description: [ aStart summary ].
	self
		assert: ((aStart steps detect: [ :each | each label = 'Render the agent configuration' ])
				message beginsWith: 'kept the render of').
	self
		assert: (GtLRenderedAgentConfiguration readFromDirectory: aWorkSession directory) digest
		equals: aDigest.
	anImages := GtLWorkbenchAgentImageConfigurationExamples new.
	aRun := anImages restartImageOf: aWorkSession.
	self assert: aFile contents equals: '# Run the examples'.
	anImages answerRefreshesOf: aWorkSession by: aRun.
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self assert: aFile contents equals: '# Run the examples, then commit'.
	self
		assert: (GtLRenderedAgentConfiguration readFromDirectory: aWorkSession directory) digest
				~= aDigest.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> aWorkSessionWithoutAnAgentBesideOneWithAnAgentHasASummary [
	<gtExample>
	<return: #GtLWorkbench>
	<gtLRequirement: 'agent-workbench/client-13.1 a work session without an agent folder beside a work session with one: launchWorkSession noAgent, listWorkSessions and waitUntilWorkSession answer its summary, which names no agent folder and no one it shares one with'>
	| aWorkbench theTools anAnswer theRows aBare |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	theTools := GtLWorkbenchMcpToolsExamples new.
	theTools
		call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
		with: {'prompt' -> 'Reply with the word READY and nothing else.'.
				'title' -> 'Port the parser'.
				'sharedAgentFolder' -> 'team'} asDictionary.
	anAnswer := theTools
			jsonOf: (theTools
					call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
					with: {'title' -> 'Only the image'.
							'noAgent' -> true} asDictionary).
	self
		assert: (anAnswer includesKey: 'errorMessage') not
		description: [ anAnswer printString ].
	aBare := aWorkbench workSessions detect: [ :each | each agentFolder isNil ].
	self assert: aBare otherWorkSessionsUsingAgentFolder isEmpty.
	self assert: aBare sharedAgentFolderText equals: ''.
	theRows := (theTools
			jsonOf: (theTools
					call: (GtLListWorkSessionsTool new workbench: aWorkbench)
					with: Dictionary new)) at: 'summaries'.
	self assert: theRows size equals: 2.
	self
		assert: ((theRows detect: [ :each | (each at: 'agent') = 'none' ])
				at: 'agentFolderSharedWith') asArray
		equals: #().
	anAnswer := theTools
			jsonOf: (theTools
					call: (GtLWaitUntilWorkSessionTool new workbench: aWorkbench)
					with: {'workSessionId' -> aBare id.
							'state' -> 'running'.
							'timeoutSeconds' -> 0} asDictionary).
	self
		assert: (anAnswer includesKey: 'errorMessage') not
		description: [ anAnswer printString ].
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> afterOneUsersRefreshTheOtherUsersRecordsStayRight [
	<gtExample>
	<return: #GtLWorkSession>
	<gtLRequirement: 'agent-workbench/request-1.8 agent-workbench/request-9.18 when one work session on a shared folder writes a file again at Refresh configuration, the other work sessions'' records no longer own the file as it was: none of them takes it for the user''s edit, the Delete of one of them leaves it to the writer, and the last Delete removes it'>
	| aWorkbench aSkill aRequest aFirst aSecond aFile anAction aPlan aFolder aDelete |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aSkill := GtLWorkSessionAgentFolderExamples new skillSourceIn: aWorkbench.
	aRequest := self claudeRequestIn: aWorkbench titled: 'Port the parser'.
	aRequest skillSources: {aSkill fullName}.
	aFirst := GtLWorkSessionAgentFolderExamples new
			runningWorkSessionAnsweringRefreshesOf: aRequest.
	aRequest := self claudeRequestIn: aWorkbench titled: 'Review the parser'.
	aRequest skillSources: {aSkill fullName}.
	aSecond := GtLWorkSessionAgentFolderExamples new
			runningWorkSessionAnsweringRefreshesOf: aRequest.
	aFile := aFirst agentFolder directory / '.claude' / 'skills' / 'gt-examples'
			/ 'SKILL.md'.
	(aSkill / 'SKILL.md') ensureDelete
		writeStreamDo: [ :aStream | aStream nextPutAll: '# Run the examples, then commit' ].
	anAction := GtLWorkbenchExamples new refreshActionOf: aSecond.
	aPlan := anAction plan.
	anAction confirm: aPlan.
	self assert: aFile contents equals: '# Run the examples, then commit'.
	aFolder := GtLAgentFolder directory: aFirst agentFolder directory.
	self
		assert: ((aFolder imageRecordsOf: aFirst name)
				anySatisfy: [ :each | each isEditedFile: '.claude/skills/gt-examples/SKILL.md' ])
				not.
	self
		assert: ((aFolder imageRecordsOf: aSecond name)
				anySatisfy: [ :each | each ownsFile: '.claude/skills/gt-examples/SKILL.md' ]).
	self assert: aFirst stopAgent isDone.
	self assert: aFirst stopImage isDone.
	aDelete := aFirst delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: aFile exists.
	self assert: aSecond stopAgent isDone.
	self assert: aSecond stopImage isDone.
	aDelete := aSecond delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: aFile exists not.
	^ aSecond
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> anAgentFolderNamedThroughALinkIsStoredByItsRealPath [
	<gtExample>
	<return: #GtLWorkSessionRequest>
	<gtLRequirement: 'agent-workbench/request-1.8 an existing agent folder named by a path through a link or with .., and the path of the setting Default shared agent folder, are stored by their real path, the path Claude Code names the folder by: its trust entry, its Claude project and the work sessions on it take that path, so that one folder has one path'>
	| aDirectory aWorkbench aLayout aReal aLink aRequest |
	aDirectory := (FileLocator temp / ('gtl-agent-folder-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	[ aWorkbench := GtLWorkbenchAgentImageSourceExamples new
			diskWorkbenchIn: aDirectory.
	aLayout := aWorkbench layout.
	aReal := aLayout realFileOf: (aDirectory / 'parser') ensureCreateDirectory.
	aLink := aDirectory / 'parser-link'.
	aDirectory fileSystem store gtlSymlink: aReal fullName at: aLink fullName.
	self assert: aLink isSymlink.
	aRequest := GtLWorkSessionRequest
			workbench: aWorkbench
			profile: (aWorkbench profileNamed: 'GT release + Claude').
	aRequest useExistingAgentFolder: aLink fullName.
	self assert: aRequest agentFolderPolicy path equals: aReal fullName.
	self assert: aRequest existingAgentFolder directory equals: aReal.
	aRequest useExistingAgentFolder: aLink fullName , '/../parser-link/.'.
	self assert: aRequest agentFolderPolicy path equals: aReal fullName.
	aWorkbench settings at: #defaultSharedAgentFolder put: aLink fullName.
	self
		assert: (GtLWorkSessionRequest
				workbench: aWorkbench
				profile: (aWorkbench profileNamed: 'GT release + Claude')) agentFolderPolicy
				path
		equals: aReal fullName ]
		ensure: [ GtLSafeDeletion new deleteTree: aDirectory ].
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> anExistingFolderTakesAnotherModelButNotOtherInstructions [
	<gtExample>
	<return: #GtLWorkSessionRequest>
	<gtLRequirement: 'agent-workbench/request-1.8 a folder holds the configuration of the work session that configured it first, its folder configuration: the agent, the sign-in type and its keys, MCP delivery into the folder and the configuration parts; a second work session with another model shares it, one with other instructions is refused with why'>
	| aWorkbench aFolder aRequest aFirst |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFolder := (aWorkbench layout root parent / 'parser') ensureCreateDirectory.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest
		useExistingAgentFolder: aFolder fullName;
		claudeModel: 'opus'.
	aFirst := self createdWorkSessionOf: aRequest.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest
		useExistingAgentFolder: aFolder fullName;
		claudeModel: 'sonnet'.
	self assert: aRequest validate isEmpty.
	aRequest instructions: 'Review, do not change.'.
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: {'the folder ' , aFolder fullName , ' was configured by ' , aFirst titleAndName
					, ', whose folder configuration differs in the configuration parts (instructions): the work sessions on one folder share its configuration; choose the same as '
					, aFirst titleAndName
					, ', or another folder (New folder, or another shared folder)'}.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> anotherBedrockRegionIsAnotherFolderConfiguration [
	<gtExample>
	<return: #GtLWorkSessionRequest>
	<gtLRequirement: 'agent-workbench/request-1.8 the Bedrock keys and values the sign-in writes into the folder are part of its folder configuration: a request with another Bedrock region than the work session that configured the folder is refused, and the refusal names the keys that differ, not their values, and its remedy: the sign-in values it was made with, which Refresh configuration keeps; with them the request fits'>
	| aWorkbench aFirst aRequest theTexts |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFirst := self
			createdWorkSessionOf: (self claudeRequestIn: aWorkbench titled: 'Port the parser').
	aWorkbench settings at: #bedrockAwsRegion put: 'us-east-1'.
	aRequest := self claudeRequestIn: aWorkbench titled: 'Review the parser'.
	theTexts := (aRequest validate collect: [ :each | each text ]) asArray.
	self assert: theTexts size equals: 1.
	self
		assert: (theTexts first
				includesSubstring: 'was configured by ' , aFirst titleAndName
						, ', whose folder configuration differs in the sign-in keys (')
		description: [ theTexts first ].
	self assert: (theTexts first includesSubstring: 'env.AWS_REGION').
	self assert: (theTexts first includesSubstring: 'us-east-1') not.
	self
		assert: (theTexts first
				includesSubstring: 'the sign-in values it was made with, which Refresh configuration keeps: the workbench''s Bedrock settings may have changed since').
	aRequest bedrockAwsRegion: 'eu-central-1'.
	self assert: aRequest validate isEmpty.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> anotherClaudeFolderThanTheOtherUsersIsANote [
	<gtExample>
	<return: #GtLWorkSessionRequest>
	<gtLRequirement: 'agent-workbench/request-1.8 work sessions on one agent folder share Claude Code''s memory, the project of their transcripts and their trust only within one Claude folder, and Codex''s memories and sessions only within one Codex home: another one than that of a work session on the folder is a note, not a refusal'>
	| aWorkbench aFirst aRequest aClaudeFolder |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFirst := self
			createdWorkSessionOf: (self claudeRequestIn: aWorkbench titled: 'Port the parser').
	aClaudeFolder := (aWorkbench agentHome / '.claude-review')
			ensureCreateDirectory.
	aRequest := self claudeRequestIn: aWorkbench titled: 'Review the parser'.
	self
		assert: (aRequest notes
				anySatisfy: [ :each | each beginsWith: 'the agent folder is shared with' ])
				not.
	aRequest claudeFolder: aClaudeFolder fullName.
	self assert: aRequest validate isEmpty.
	self
		assert: (aRequest notes
				includes: 'the agent folder is shared with ' , aFirst titleAndName
						, ', which runs Claude Code with the Claude folder '
						, (aFirst spec agentKind claudeFolderIn: aFirst) fullName
						, ': this work session, with ' , aClaudeFolder fullName
						, ', does not share their memory, the project of their transcripts or their trust').
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> anotherCodexHomeThanTheOtherUsersIsANote [
	<gtExample>
	<return: #GtLWorkSessionRequest>
	<gtLRequirement: 'agent-workbench/request-1.8 work sessions on one agent folder share Codex''s memories, sessions and trust of the folder only within one Codex home: another one than that of a work session on the folder is a note, not a refusal'>
	| aWorkbench aFirst aRequest aHome |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFirst := self
			createdWorkSessionOf: (self codexRequestIn: aWorkbench titled: 'Port the parser').
	aHome := (aWorkbench agentHome / '.codex-review') ensureCreateDirectory.
	aRequest := self codexRequestIn: aWorkbench titled: 'Review the parser'.
	aRequest codexHome: aHome fullName.
	self assert: aRequest validate isEmpty.
	self
		assert: (aRequest notes
				includes: 'the agent folder is shared with ' , aFirst titleAndName
						, ', which runs Codex with the Codex home '
						, (aFirst spec agentKind codexHomeIn: aFirst) fullName
						, ': this work session, with ' , aHome fullName
						, ', does not share their memories, their sessions or their trust of the folder').
	^ aRequest
]

{ #category : 'support' }
GtLWorkbenchSharedAgentFolderExamples >> claudeRequestIn: aWorkbench titled: aTitle [
	"A Claude Code request in a Terminal whose agent starts in the shared agent folder team."

	^ (GtLWorkbenchExamples new requestIn: aWorkbench)
		title: aTitle;
		useSharedAgentFolder: 'team';
		yourself
]

{ #category : 'support' }
GtLWorkbenchSharedAgentFolderExamples >> codexRequestIn: aWorkbench titled: aTitle [
	"A Codex request in a Terminal whose agent starts in the shared agent folder team."

	| aRequest |
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			title: aTitle;
			yourself.
	aRequest
		useCodexInTerminal;
		useSharedAgentFolder: 'team'.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> codexWorkSessionsInASharedFolderPassTheirServersOnTheCommandLine [
	<gtExample>
	<return: #GtLWorkbench>
	<gtLRequirement: 'agent-workbench/request-1.8 agent-workbench/request-12.1 two Codex work sessions in a Terminal in one shared folder each pass their own GT image''s MCP server in the one -c mcp_servers override of their command line; the folder gets no .codex/config.toml, so neither sees the other''s server'>
	| aWorkbench aFirst aSecond aFolder theLines |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFirst := self
			createdWorkSessionOf: (self codexRequestIn: aWorkbench titled: 'Port the parser').
	aFirst agent currentConversation conversationId: '019a-0001'.
	aSecond := self
			createdWorkSessionOf: (self codexRequestIn: aWorkbench titled: 'Review the parser').
	aFolder := aWorkbench layout root / 'agents-shared' / 'team'.
	self assert: aSecond agentFolder directory equals: aFolder.
	self assert: (aFolder / '.codex' / 'config.toml') exists not.
	theLines := {aFirst.
			aSecond} collect: [ :each | GtLWorkbenchExamples new commandLineOf: each ].
	self
		assert: theLines
		equals: (#('8300' '8301')
				collect: [ :aPort | 
					'exec ''codex'' -C ''' , aFolder fullName
						, ''' -c ''mcp_servers={gtoolkit={url="http://127.0.0.1:' , aPort
						, '/"}}'' -a on-request -s workspace-write -- "$(cat '''
						, ((aPort = '8300' ifTrue: [ aFirst ] ifFalse: [ aSecond ])
								fileNamed: 'prompt-'
										, (aPort = '8300' ifTrue: [ aFirst ] ifFalse: [ aSecond ]) agent currentRun
												launchId , '.md') fullName , ''')"' ]).
	^ aWorkbench
]

{ #category : 'support' }
GtLWorkbenchSharedAgentFolderExamples >> createdWorkSessionOf: aRequest [
	| anOperation |
	self
		assert: aRequest validate isEmpty
		description: [ (aRequest validate collect: [ :each | each text ]) printString ].
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	^ anOperation workSession
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> deleteKeepsAFolderOfAgentsSharedAlsoChosenByItsPath [
	<gtExample>
	<return: #GtLWorkbench>
	<gtLRequirement: 'agent-workbench/request-1.8 agent-workbench/rule-14 no Delete deletes a folder of <root>/agents-shared, also one the last work session on it chose by its path as an existing folder, with Delete with agent folder'>
	| aWorkbench aFirst aSecond aFolder aRequest aDelete |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFirst := self
			createdWorkSessionOf: (self claudeRequestIn: aWorkbench titled: 'Port the parser').
	aFolder := aFirst agentFolder directory.
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			title: 'Review the parser';
			yourself.
	aRequest useExistingAgentFolder: aFolder fullName.
	aSecond := self createdWorkSessionOf: aRequest.
	self assert: aSecond agentFolder directory equals: aFolder.
	self assert: aFirst stopAgent isDone.
	self assert: aFirst stopImage isDone.
	aDelete := aFirst deleteWithAgentFolder.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: aSecond stopAgent isDone.
	self assert: aSecond stopImage isDone.
	self
		assert: ((GtLWorkSessionDeletion workSession: aSecond withAgentFolder: true)
				agentFolderIntent
				beginsWith: 'keeps the shared agent folder ' , aFolder fullName)
		description: [ (GtLWorkSessionDeletion
				workSession: aSecond
				withAgentFolder: true) agentFolderIntent ].
	aDelete := aSecond deleteWithAgentFolder.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: aWorkbench workSessions isEmpty.
	self assert: aFolder exists.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> deleteLeavesNoEmptyClaudeFolderInAnExistingFolder [
	<gtExample>
	<return: #GtLWorkbench>
	<gtLRequirement: 'agent-workbench/request-1.8 the last Delete of a work session on an existing folder of the user removes what the workbench wrote there and leaves no .claude folder it emptied; the folder stays'>
	| aWorkbench aFolder aRequest aWorkSession aDelete |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFolder := (aWorkbench layout root parent / 'parser') ensureCreateDirectory.
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			title: 'Port the parser';
			yourself.
	aRequest useExistingAgentFolder: aFolder fullName.
	aWorkSession := self createdWorkSessionOf: aRequest.
	self assert: (aFolder / '.claude') isDirectory.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aDelete := aWorkSession delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: aFolder exists.
	self assert: (aFolder / '.claude') exists not.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> deleteNeverDeletesASharedFolder [
	<gtExample>
	<return: #GtLWorkbench>
	<gtLRequirement: 'agent-workbench/request-1.8 agent-workbench/rule-14 no Delete deletes a shared agent folder, nor the trust the workbench added for it: not while another work session uses it, not for the last one, not with Delete with agent folder; the intent says so, and that the conversations stay in the Claude folder with Claude Code''s memory of the folder; the last one removes what its agent image alone wrote, and the next work session configures the folder again, also with another configuration'>
	| aWorkbench aFirst aSecond aFolder aDelete aRequest aTrustFile |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFirst := self
			createdWorkSessionOf: (self claudeRequestIn: aWorkbench titled: 'Port the parser').
	aSecond := self
			createdWorkSessionOf: (self claudeRequestIn: aWorkbench titled: 'Review the parser').
	aFolder := aFirst agentFolder directory.
	aTrustFile := aFirst spec agentKind trustFileIn: aFirst.
	self
		assert: (((GtLCanonicalJson readFile: aTrustFile) at: 'projects')
				includesKey: aFolder fullName).
	self assert: aSecond stopAgent isDone.
	self assert: aSecond stopImage isDone.
	aDelete := aSecond deleteWithAgentFolder.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: (aFolder / 'CLAUDE.md') exists.
	self
		assert: (GtLWorkSessionDeletion workSession: aFirst withAgentFolder: true)
				agentFolderIntent
		equals: 'keeps the shared agent folder ' , aFolder fullName
				, ' for the next work session that shares it, which configures it again; removes what this work session''s agent image alone wrote there and nobody changed; the conversations stay in its Claude folder '
				, (aFirst spec agentKind claudeFolderIn: aFirst) fullName
				, ', with Claude Code''s memory of the folder'.
	self
		assert: (GtLWorkSessionDeletion workSession: aFirst withAgentFolder: true) trustIntent
		equals: 'keeps the trust entry: the shared folder stays for the next work session'.
	self assert: aFirst stopAgent isDone.
	self assert: aFirst stopImage isDone.
	aDelete := aFirst deleteWithAgentFolder.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: aWorkbench workSessions isEmpty.
	self assert: aFolder exists.
	self assert: (aFolder / 'CLAUDE.md') exists not.
	self assert: (GtLAgentFolder directory: aFolder) configurationOwnerRecord isNil.
	self
		assert: (((GtLCanonicalJson readFile: aTrustFile) at: 'projects')
				includesKey: aFolder fullName).
	aRequest := self claudeRequestIn: aWorkbench titled: 'Port the parser again'.
	aRequest instructions: 'Review, do not change.'.
	self
		assert: (self createdWorkSessionOf: aRequest) agentFolder directory
		equals: aFolder.
	self assert: (aFolder / 'CLAUDE.md') contents equals: 'Review, do not change.'.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> deleteRemovesOnlyTheTrustEntriesTheWorkbenchAddedPerClaudeFolder [
	<gtExample>
	<return: #GtLWorkbench>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-1.8 the trust entry of an agent folder is one per Claude folder: the workbench records in which Claude folder''s file it added one, and Delete removes only those, once no other work session on the folder keeps its trust in that file; an entry the user had, with its approvals, stays'>
	| aWorkbench aFolder aFirst aSecond aRequest aClaudeFolder aUsersFile aFirstFile anEntry aDelete |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFolder := (aWorkbench layout root parent / 'parser') ensureCreateDirectory.
	aClaudeFolder := (aWorkbench agentHome / '.claude-review')
			ensureCreateDirectory.
	aUsersFile := aClaudeFolder / '.claude.json'.
	anEntry := OrderedDictionary new
			at: 'hasTrustDialogAccepted' put: true;
			at: 'allowedTools' put: #('Bash(make test)');
			yourself.
	GtLCanonicalJson
		writeInGivenOrder: (OrderedDictionary new
				at: 'projects'
					put: (OrderedDictionary new
							at: aFolder fullName put: anEntry;
							yourself);
				yourself)
		toFile: aUsersFile.
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			title: 'Port the parser';
			yourself.
	aRequest useExistingAgentFolder: aFolder fullName.
	aFirst := self createdWorkSessionOf: aRequest.
	aFirstFile := aFirst spec agentKind trustFileIn: aFirst.
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			title: 'Review the parser';
			yourself.
	aRequest useExistingAgentFolder: aFolder fullName.
	aRequest claudeFolder: aClaudeFolder fullName.
	aSecond := self createdWorkSessionOf: aRequest.
	self assert: (aSecond spec agentKind trustFileIn: aSecond) equals: aUsersFile.
	self assert: aFirstFile ~= aUsersFile.
	self assert: aFirst stopAgent isDone.
	self assert: aFirst stopImage isDone.
	aDelete := aFirst delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self
		assert: (((GtLCanonicalJson readFile: aFirstFile) at: 'projects')
				includesKey: aFolder fullName) not.
	self
		assert: (GtLWorkSessionDeletion workSession: aSecond withAgentFolder: false) trustIntent
		equals: 'keeps the trust entry: the workbench did not add it'.
	self assert: aSecond stopAgent isDone.
	self assert: aSecond stopImage isDone.
	aDelete := aSecond delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self
		assert: (((GtLCanonicalJson readFile: aUsersFile) at: 'projects') at: aFolder fullName)
		equals: anEntry.
	^ aWorkbench
]

{ #category : 'support' }
GtLWorkbenchSharedAgentFolderExamples >> filesOf: aDirectory [
	"Each file of the agent configuration under aDirectory by its path relative to it -> its contents, in the order of the paths; the agent images' records of the folder (.gtl-image-configuration.json) and the workbench's manifest are left out."

	^ (((aDirectory allFiles
		reject: [ :each | #('.gtl-image-configuration.json' '.gtl-workbench.json') includes: each basename ])
		collect: [ :each | (each relativeTo: aDirectory) pathString -> each contents ])
		asSortedCollection: [ :a :b | a key <= b key ]) asArray
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> launchWorkSessionTakesASharedAgentFolder [
	<gtExample>
	<return: #GtLWorkbench>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/request-1.8 launchWorkSession takes sharedAgentFolder, the name of a shared agent folder, and refuses it together with existingAgentFolder; listWorkSessions reports the agent folder, the shared folder''s name and the other work sessions that use it'>
	| aWorkbench theTools theRows anAnswer |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	theTools := GtLWorkbenchMcpToolsExamples new.
	#('Port the parser' 'Review the parser')
		do: [ :aTitle | 
			theTools
				call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
				with: {'prompt' -> 'Reply with the word READY and nothing else.'.
						'title' -> aTitle.
						'sharedAgentFolder' -> 'team'} asDictionary ].
	theRows := (theTools
			jsonOf: (theTools
					call: (GtLListWorkSessionsTool new workbench: aWorkbench)
					with: Dictionary new)) at: 'summaries'.
	self
		assert: (theRows collect: [ :each | each at: 'agentFolder' ]) asSet
		equals: {(aWorkbench layout root / 'agents-shared' / 'team') fullName} asSet.
	self
		assert: (theRows collect: [ :each | each at: 'sharedAgentFolder' ]) asArray
		equals: #('team' 'team').
	self
		assert: (theRows collect: [ :each | (each at: 'agentFolderSharedWith') asArray ]) asSet
		equals: (aWorkbench workSessions collect: [ :each | {each name} ]) asSet.
	anAnswer := theTools
			call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
			with: {'prompt' -> 'Reply with the word READY and nothing else.'.
					'sharedAgentFolder' -> 'team'.
					'existingAgentFolder' -> '/tmp/parser'} asDictionary.
	self
		assert: ((theTools jsonOf: anAnswer) at: 'errorMessage')
		equals: 'launch arguments existingAgentFolder and sharedAgentFolder exclude each other: each names the agent folder'.
	self assert: aWorkbench workSessions size equals: 2.
	^ aWorkbench
]

{ #category : 'support' }
GtLWorkbenchSharedAgentFolderExamples >> prepareFolderMessageOf: aWorkSession [
	"What the Prepare agent folder step of the work session's Create said."

	^ ((aWorkSession operations
		detect: [ :anOperation | anOperation steps anySatisfy: [ :each | each label = 'Prepare agent folder' ] ])
		steps detect: [ :each | each label = 'Prepare agent folder' ]) message
]

{ #category : 'support' }
GtLWorkbenchSharedAgentFolderExamples >> rowOf: aLabel in: aWorkSession [
	^ (aWorkSession agentOverviewRows detect: [ :each | each label = aLabel ]) text
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> sharedFolderNamesFollowTheRuleOfNewFolderNames [
	<gtExample>
	<return: #GtLWorkSessionRequest>
	<gtLRequirement: 'agent-workbench/request-1.8 a shared agent folder''s name, in a request and in the setting Default shared agent folder, follows the rule of new folder names, lower-case letters a-z, digits and -: no name reaches above agents-shared, begins with a dot, or shares a folder or a Claude project with another name; the setting takes an absolute path, not the root'>
	| aWorkbench aType aRequest problemsOf |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aType := GtLSharedAgentFolderSettingType new.
	aRequest := self claudeRequestIn: aWorkbench titled: 'Port the parser'.
	problemsOf := [ :aName | 
		aRequest useSharedAgentFolder: aName.
		aRequest agentFolderPolicy problemsFor: aRequest ].
	#('..' '.x' 'a/b' 'Team' 'team.x' 'team_x' '-team')
		do: [ :aName | 
			self
				assert: (problemsOf value: aName) size = 1
				description: [ aName , ' is taken' ].
			self
				assert: (aType problemOfText: aName) notNil
				description: [ aName , ' is taken by the setting' ] ].
	self assert: (problemsOf value: 'team-x') isEmpty.
	self assert: (aType problemOfText: 'team-x') isNil.
	self
		assert: (problemsOf value: 'Team') first
		equals: 'no shared agent folder ''Team'': ''Team'' may only have lower-case letters a-z, digits and -'.
	self assert: (aType problemOfText: '/') notNil.
	self assert: (aType problemOfText: '/tmp/parser') isNil.
	self assert: (aType problemOfText: '') isNil.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> theDefaultSharedAgentFolderIsTakenOnlyWhenItFits [
	<gtExample>
	<return: #GtLWorkbench>
	<gtLRequirement: 'agent-workbench/request-1.8 agent-workbench/client-13.1 a new request takes the Default shared agent folder, fitted when it is made and after each edit of its folder configuration (its agent, instructions, skills, sign-in), and in launchWorkSession with all its arguments, also after a plan was made, whose Run is then refused as stale; a folder another work session configured since, with no edit, is a refusal at Create; only when its folder configuration is that of the work session that configured the folder, or nobody configured it: otherwise it gets a new folder of its own, with a note that names the folder, that work session and what differs, also in the notes of launchWorkSession''s answer; launchWorkSession newAgentFolder true asks for a new folder of its own'>
	| aWorkbench aFolder aFirst aRequest theNotes theTools anAnswer aPlan anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings at: #defaultSharedAgentFolder put: 'team'.
	aFolder := aWorkbench layout root / 'agents-shared' / 'team'.
	aFirst := self
			createdWorkSessionOf: ((GtLWorkbenchExamples new requestIn: aWorkbench)
					title: 'Port the parser';
					yourself).
	self assert: aFirst agentFolder directory equals: aFolder.
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			title: 'Review the parser';
			yourself.
	self assert: aRequest agentFolderPolicy formChoice equals: #sharedFolder.
	aRequest useCodexInTerminal.
	self assert: aRequest agentFolderPolicy formChoice equals: #newFolder.
	self assert: aRequest validate isEmpty.
	theNotes := aRequest notes
			select: [ :each | each beginsWith: 'a new agent folder of its own' ].
	self
		assert: theNotes asArray
		equals: {'a new agent folder of its own: the Default shared agent folder '
					, aFolder fullName , ' was configured by ' , aFirst titleAndName
					, ', whose folder configuration differs in the agent (Claude Code, not Codex); choose Shared folder or Existing folder to share a folder'}.
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			title: 'Review the parser';
			yourself.
	aPlan := aRequest createPlan.
	self
		assert: aPlan plannedSpec agentFolderPolicy formChoice
		equals: #sharedFolder.
	aRequest instructions: 'Only the lexer.'.
	self assert: aRequest agentFolderPolicy formChoice equals: #newFolder.
	self assert: aRequest validate isEmpty.
	self
		assert: (aRequest notes
				select: [ :each | each beginsWith: 'a new agent folder of its own' ])
				asArray
		equals: {'a new agent folder of its own: the Default shared agent folder '
					, aFolder fullName , ' was configured by ' , aFirst titleAndName
					, ', whose folder configuration differs in the configuration parts (instructions); choose Shared folder or Existing folder to share a folder'}.
	anOperation := aPlan run.
	self assert: anOperation isRefused.
	self
		assert: (anOperation summary includesSubstring: aPlan staleReason)
		description: [ anOperation summary ].
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			title: 'Review the parser';
			yourself.
	self assert: aRequest agentFolderPolicy formChoice equals: #sharedFolder.
	aRequest skillSources: #('/home/skills').
	self assert: aRequest agentFolderPolicy formChoice equals: #newFolder.
	aRequest skillSources: #().
	self assert: aRequest agentFolderPolicy formChoice equals: #sharedFolder.
	aRequest useClaudeSetupChoice: #none.
	self assert: aRequest agentFolderPolicy formChoice equals: #newFolder.
	self
		assert: (aRequest notes
				anySatisfy: [ :each | 
					(each beginsWith: 'a new agent folder of its own')
						and: [ each includesSubstring: 'differs in the sign-in type' ] ])
		description: [ aRequest notes printString ].
	aWorkbench settings at: #defaultSharedAgentFolder put: 'lexer'.
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			title: 'Review the lexer';
			yourself.
	self assert: aRequest agentFolderPolicy name equals: 'lexer'.
	self
		assert: (self
				createdWorkSessionOf: ((self codexRequestIn: aWorkbench titled: 'Port the lexer')
						useSharedAgentFolder: 'lexer';
						yourself)) agent isRunAlive.
	self assert: aRequest agentFolderPolicy name equals: 'lexer'.
	self assert: aRequest validate notEmpty.
	self assert: (aWorkbench create: aRequest) isRefused.
	aWorkbench settings at: #defaultSharedAgentFolder put: 'team'.
	theTools := GtLWorkbenchMcpToolsExamples new.
	anAnswer := theTools
			jsonOf: (theTools
					call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
					with: {'prompt' -> 'Reply with the word READY and nothing else.'.
							'title' -> 'A Codex worker'.
							'agent' -> GtLCodexAgentKind toolName} asDictionary).
	self
		assert: ((anAnswer at: 'notes' ifAbsent: [ #() ])
				anySatisfy: [ :each | 
					each
						beginsWith: 'a new agent folder of its own: the Default shared agent folder '
								, aFolder fullName ])
		description: [ anAnswer printString ].
	anAnswer := theTools
			jsonOf: (theTools
					call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
					with: {'prompt' -> 'Reply with the word READY and nothing else.'.
							'title' -> 'A lexer worker'.
							'instructions' -> 'Only the lexer.'} asDictionary).
	self
		assert: ((anAnswer at: 'notes' ifAbsent: [ #() ])
				anySatisfy: [ :each | 
					(each
						beginsWith: 'a new agent folder of its own: the Default shared agent folder '
								, aFolder fullName) and: [ each includesSubstring: '(instructions)' ] ])
		description: [ anAnswer printString ].
	self
		assert: (aWorkbench workSessions detect: [ :each | each title = 'A lexer worker' ])
				agentFolder directory parent
		equals: aWorkbench layout root / 'agents'.
	anAnswer := theTools
			jsonOf: (theTools
					call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
					with: {'prompt' -> 'Reply with the word READY and nothing else.'.
							'title' -> 'A worker'.
							'newAgentFolder' -> true} asDictionary).
	self
		assert: (anAnswer includesKey: 'errorMessage') not
		description: [ anAnswer printString ].
	self
		assert: (aWorkbench workSessions detect: [ :each | each title = 'A worker' ])
				agentFolder directory parent
		equals: aWorkbench layout root / 'agents'.
	anAnswer := theTools
			jsonOf: (theTools
					call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
					with: {'prompt' -> 'Reply with the word READY and nothing else.'.
							'newAgentFolder' -> true.
							'sharedAgentFolder' -> 'team'} asDictionary).
	self
		assert: (anAnswer at: 'errorMessage')
		equals: 'launch arguments sharedAgentFolder and newAgentFolder exclude each other: each names the agent folder'.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> theDefaultSharedAgentFolderSettingPreselectsTheFolder [
	<gtExample>
	<return: #GtLWorkbench>
	<gtLRequirement: 'agent-workbench/request-1.8 the workbench setting Default shared agent folder pre-selects the agent folder of a new request: a name is the shared agent folder of that name, an absolute path that existing folder, empty a new folder of its own; a request may choose another'>
	| aWorkbench aRequest aFolder |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self
		assert: (GtLWorkbenchExamples new requestIn: aWorkbench) agentFolderPolicy formChoice
		equals: #newFolder.
	aWorkbench settings at: #defaultSharedAgentFolder put: 'team'.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: aRequest agentFolderPolicy formChoice equals: #sharedFolder.
	self assert: aRequest agentFolderPolicy name equals: 'team'.
	self
		assert: (self createdWorkSessionOf: aRequest) agentFolder directory
		equals: aWorkbench layout root / 'agents-shared' / 'team'.
	aFolder := (aWorkbench layout root parent / 'parser') ensureCreateDirectory.
	aWorkbench settings at: #defaultSharedAgentFolder put: aFolder fullName.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: aRequest agentFolderPolicy formChoice equals: #existingFolder.
	self assert: aRequest agentFolderPolicy formText equals: aFolder fullName.
	aRequest useNewAgentFolder.
	self assert: aRequest agentFolderPolicy formChoice equals: #newFolder.
	aWorkbench settings at: #defaultSharedAgentFolder put: nil.
	self
		assert: (GtLWorkbenchExamples new requestIn: aWorkbench) agentFolderPolicy formChoice
		equals: #newFolder.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> theFolderConfigurationHoldsWhatIsWrittenIntoTheFolder [
	<gtExample>
	<return: #GtLWorkSessionRequest>
	<gtLRequirement: 'agent-workbench/request-1.8 the folder configuration holds what a work session writes into the agent folder: an MCP delivery into the folder (.mcp.json) for Claude Code and the hooks file for Codex; another MCP delivery that writes nothing there shares the folder'>
	| aWorkbench aRequest aRefusal |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self
		createdWorkSessionOf: (self claudeRequestIn: aWorkbench titled: 'Port the parser').
	aRequest := self claudeRequestIn: aWorkbench titled: 'Review the parser'.
	aRequest useMcpDeliveryChoice: #runFile.
	self assert: aRequest validate isEmpty.
	aRequest useMcpDeliveryChoice: #agentFolder.
	aRefusal := (aRequest validate collect: [ :each | each text ]) asArray.
	self assert: aRefusal size equals: 1.
	self
		assert: (aRefusal first
				includesSubstring: 'differs in the MCP delivery into the folder:')
		description: [ aRefusal first ].
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self
		createdWorkSessionOf: (self codexRequestIn: aWorkbench titled: 'Port the parser').
	aRequest := self codexRequestIn: aWorkbench titled: 'Review the parser'.
	self assert: aRequest validate isEmpty.
	aRequest
		editCodex: [ :aKind | aKind settings writesHooks: aKind settings writesHooks not ].
	aRefusal := (aRequest validate collect: [ :each | each text ]) asArray.
	self assert: aRefusal size equals: 1.
	self
		assert: (aRefusal first includesSubstring: 'differs in the Codex hooks:')
		description: [ aRefusal first ].
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> theFolderKeepsDigestsAndARefusalNamesOnlyThePartsThatDiffer [
	<gtExample>
	<return: #GtLWorkSessionRequest>
	<gtLRequirement: 'agent-workbench/request-1.8 the manifest of a folder keeps of the folder configuration of the work session that configured it the names of the parts and keys and a digest of each value and text, never the values or the instructions: a refusal names only the types of configuration parts whose records differ'>
	| aWorkbench aFirst aRequest aRecord theTexts |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFirst := self
			createdWorkSessionOf: ((self claudeRequestIn: aWorkbench titled: 'Port the parser')
					instructions: 'Port the parser to the new grammar.';
					skillSources: #('/skills/parsing');
					yourself).
	aRecord := (aFirst agentFolder manifest at: 'configurationOwner')
			at: 'configuration'.
	self
		assert: ((aRecord at: 'parts') collect: [ :each | each at: 'type' ]) asArray
		equals: #('instructions' 'skills').
	self
		assert: ((((aRecord at: 'agent') at: 'settingsKeys')
				collect: [ :each | '.' join: each second ]) includes: 'env.AWS_REGION').
	#('eu-central-1' 'grammar' '/skills/parsing')
		do: [ :aValue | 
			self
				assert: ((GtLCanonicalJson textOf: aRecord) includesSubstring: aValue) not
				description: [ aValue ] ].
	aRequest := (self claudeRequestIn: aWorkbench titled: 'Review the parser')
			instructions: 'Review the parser.';
			skillSources: #('/skills/parsing');
			yourself.
	self
		assert: (aFirst agentFolder configurationDifferencesFrom: aRequest spec)
		equals: #('configuration parts (instructions)').
	theTexts := (aRequest validate collect: [ :each | each text ]) asArray.
	self
		assert: (theTexts first
				includesSubstring: 'differs in the configuration parts (instructions):')
		description: [ theTexts first ].
	aRequest instructions: 'Port the parser to the new grammar.'.
	self assert: aRequest validate isEmpty.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> theFormListsTheFoldersInUseAndAClickSharesOne [
	<gtExample>
	<return: #BlScripter>
	<gtLRequirement: 'agent-workbench/request-1.8 agent-workbench/request-12.4 the Agent folder section of the New session form offers a new folder of its own, a shared folder by name, or an existing folder by path; while it shares a folder it lists the agent folders other work sessions use outside their session folders, with their titles and names, only those of the request''s agent, since a folder holds one agent, and a click chooses one; its note names the folder, says with whom it is shared and when its configuration is written, and the summary says it too'>
	| aWorkbench aFirst aRequest aForms aScripter aForm |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFirst := self
			createdWorkSessionOf: (self claudeRequestIn: aWorkbench titled: 'Port the parser').
	self
		createdWorkSessionOf: ((GtLWorkbenchExamples new requestIn: aWorkbench)
				title: 'Try the lexer';
				useAgentFolderInsideTheWorkSession;
				yourself).
	self
		createdWorkSessionOf: ((self codexRequestIn: aWorkbench titled: 'Port the lexer')
				useSharedAgentFolder: 'lexer';
				yourself).
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aForms := GtLWorkbenchRequestFormExamples new.
	aScripter := aForms scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self assert: (aForms isShown: #'agent-folders-in-use' in: aScripter) not.
	self assert: (aForm summaryOf: #agentFolder) equals: 'new folder'.
	aForms click: #sharedFolder in: aScripter.
	self assert: aRequest agentFolderPolicy name equals: 'default'.
	self assert: (aForms isShown: #'agent-folders-in-use' in: aScripter).
	self
		assert: (aScripter element query // #'agent-folder-in-use-1') anyOne label asString
		equals: 'agents-shared/team'.
	self
		assert: (aScripter element query // #'agent-folder-in-use-users-1') anyOne text asString
		equals: 'used by ' , aFirst titleAndName.
	self assert: (aScripter element query // #'agent-folder-in-use-2') isEmpty.
	aForms click: #'agent-folder-in-use-1' in: aScripter.
	self assert: aRequest agentFolderPolicy name equals: 'team'.
	self
		assert: (aForm summaryOf: #agentFolder)
		equals: 'shared folder team · shared with ' , aFirst titleAndName.
	self
		assert: (aScripter element query // #'agent-folder-note') anyOne text asString
		equals: 'agents-shared/team; shared with ' , aFirst titleAndName
				, '; its configuration is written once; Refresh configuration writes it again'.
	self assert: aRequest validate isEmpty.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> theSecondWorkSessionOnAFolderIsToldOnlyOfValuesThatDiffer [
	<gtExample>
	<return: #GtLWorkSessionRequest>
	<gtLRequirement: 'agent-workbench/request-1.8 agent-workbench/request-9.10 a request on a folder is told what the folder keeps of its own only for a value other than the one the request would write: the Bedrock keys the first work session on a shared folder wrote are no note for the second, a value the user changed is'>
	| aWorkbench aFirst aRequest aSettings keptNotes |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFirst := self
			createdWorkSessionOf: (self claudeRequestIn: aWorkbench titled: 'Port the parser').
	aSettings := aFirst agentFolder directory / '.claude' / 'settings.local.json'.
	self assert: aSettings exists.
	self assert: (aSettings contents includesSubstring: 'AWS_REGION').
	keptNotes := [ :aRequestToAsk | 
		(aRequestToAsk notes
			select: [ :each | each beginsWith: 'the agent folder keeps its own' ])
			asArray ].
	aRequest := self claudeRequestIn: aWorkbench titled: 'Review the parser'.
	self assert: (keptNotes value: aRequest) equals: #().
	aSettings
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: (aSettings contents
						copyReplaceAll: 'eu.anthropic.claude-haiku-5-5'
						with: 'eu.anthropic.claude-haiku-5-6') ].
	aRequest := self claudeRequestIn: aWorkbench titled: 'Review the parser'.
	self
		assert: (keptNotes value: aRequest) size = 1
		description: [ (keptNotes value: aRequest) printString ].
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> theSecondWorkSessionWritesNothingTheFirstWrote [
	<gtExample>
	<return: #GtLWorkSession>
	<gtLRequirement: 'agent-workbench/request-1.8 agent-workbench/client-6.1 the first work session on a shared folder writes its configuration; a second one with the same folder configuration finds it written and writes nothing: every file of the configuration stays as it was, and its agent image only adds its record of what it shares'>
	| aWorkbench aSkill aRequest aFirst aFolder theFiles aSecond |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aSkill := GtLWorkSessionAgentFolderExamples new skillSourceIn: aWorkbench.
	aRequest := self claudeRequestIn: aWorkbench titled: 'Port the parser'.
	aRequest skillSources: {aSkill fullName}.
	aFirst := self createdWorkSessionOf: aRequest.
	aFolder := aFirst agentFolder directory.
	self
		assert: (aFolder / '.claude' / 'skills' / 'gt-examples' / 'SKILL.md') contents
		equals: '# Run the examples'.
	self
		assert: (self prepareFolderMessageOf: aFirst)
		equals: 'created: the configuration is written once; Refresh configuration writes it again'.
	theFiles := self filesOf: aFolder.
	aRequest := self claudeRequestIn: aWorkbench titled: 'Review the parser'.
	aRequest
		skillSources: {aSkill fullName};
		claudeModel: 'sonnet'.
	aSecond := self createdWorkSessionOf: aRequest.
	self
		assert: (self prepareFolderMessageOf: aSecond)
		equals: 'reused, configured by ' , aFirst name
				, ': the agent image writes only what the folder lacks'.
	self assert: (self filesOf: aFolder) equals: theFiles.
	^ aSecond
]

{ #category : 'examples' }
GtLWorkbenchSharedAgentFolderExamples >> twoWorkSessionsShareAFolderWithOtherModelsAndRunModes [
	<gtExample>
	<return: #GtLWorkbench>
	<gtLRequirement: 'agent-workbench/request-1.8 two work sessions start their agent in one shared agent folder <root>/agents-shared/<name>, made at the first start, with another model and another run mode: the run choices are not part of the folder''s configuration; each says with whom it shares the folder'>
	| acp aWorkbench aRequest aFirst aSecond aFolder |
	acp := GtLWorkbenchAcpExamples new.
	aWorkbench := acp workbenchWithNpm: #installs.
	acp acpImageOf: aWorkbench.
	aFolder := aWorkbench layout root / 'agents-shared' / 'team'.
	aRequest := self claudeRequestIn: aWorkbench titled: 'Port the parser'.
	aRequest claudeModel: 'opus'.
	self assert: aFolder exists not.
	aFirst := self createdWorkSessionOf: aRequest.
	self assert: aFirst agentFolder directory equals: aFolder.
	self assert: aFirst agentFolder isCreatedByWorkbench.
	aRequest := (acp acpRequestIn: aWorkbench)
			title: 'Review the parser';
			useSharedAgentFolder: 'team';
			yourself.
	aRequest claudeModel: 'sonnet'.
	self
		assert: aRequest agentFolderUsersText
		equals: 'shared with ' , aFirst titleAndName.
	aSecond := self createdWorkSessionOf: aRequest.
	self assert: aSecond agentFolder directory equals: aFolder.
	self assert: aSecond runMode drivesTheAgentThroughAcp.
	self assert: aFirst runMode drivesTheAgentThroughAcp not.
	self assert: aSecond spec agentKind settings model equals: 'sonnet'.
	self
		assert: aFirst sharedAgentFolderText
		equals: 'shared with ' , aSecond titleAndName.
	self
		assert: (self rowOf: 'Agent folder' in: aSecond)
		equals: aFolder fullName , ' · shared with ' , aFirst titleAndName.
	self
		assert: (self rowOf: 'Agent configuration' in: aSecond)
		equals: 'written once; Refresh configuration writes it again'.
	^ aWorkbench
]
