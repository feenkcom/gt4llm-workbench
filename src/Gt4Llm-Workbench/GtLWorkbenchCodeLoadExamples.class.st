"
I show that loading this version of the code into a running manager leaves the objects an earlier version made working. A slot this version added is nil in them: each example makes such an object (a finished operation, a list row, the conversation chooser, the New session form, a step that sends onEnd:) and uses it as the manager then does.
"
Class {
	#name : 'GtLWorkbenchCodeLoadExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchCodeLoadExamples >> aListRowOfAnEarlierVersionRepaints [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 once this code is loaded into a running manager, a row that the earlier version made in an open workbench list or Start card repaints on a status change, with the line of what the agent does now'>
	| aRow |
	aRow := GtLWorkSessionRowElement new
			workSession: GtLWorkbenchExamples new workSessionWithConversation.
	self asMadeByAnEarlierVersion: aRow without: #(#isCompact).
	aRow updateContent.
	self
		assert: (aRow shownLines includes: 'running mcp__gt-image__examplesInClassesRun').
	^ aRow
]

{ #category : 'examples' }
GtLWorkbenchCodeLoadExamples >> aNewSessionFormOfAnEarlierVersionTakesTheNextEdit [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 agent-workbench/request-11.1 once this code is loaded into a running manager, a New session form that an earlier version made, pinned or open, takes the next edit and validates it, its request of the earlier shape too; its conversation part stays as the earlier version made it until the form is opened again'>
	| aWorkbench aForm |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aForm := GtLWorkSessionRequestElement new request: aWorkbench newSessionDraft.
	self
		asMadeByAnEarlierVersion: aForm
		without: #(#conversationSearchButton #clearConversationButton).
	self asMadeByAnEarlierVersion: aForm request without: #(#refusals #lastRefusal).
	aForm request title: 'After the load'.
	aForm validate.
	self assert: (aForm query // #'request-problem') all isEmpty.
	self assert: (aForm query // #create) anyOne isEnabled.
	self assert: aForm request title equals: 'After the load'.
	self asMadeByAnEarlierVersion: aForm without: #(#conversationBlock).
	aForm validate.
	self assert: (aForm query // #create) anyOne isEnabled.
	^ aForm
]

{ #category : 'examples' }
GtLWorkbenchCodeLoadExamples >> aNewSessionFormOfAnEarlierVersionWithoutTheAgentBlockTakesTheNextEdit [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.4 once this code is loaded into a running manager, a New session form that an earlier version made, without the agent block and the sections of the agent kind, takes the next edit, refreshes and validates it; its agent sections stay as they were until the form is opened again'>
	| aWorkbench aForm |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aForm := GtLWorkSessionRequestElement new request: aWorkbench newSessionDraft.
	self
		asMadeByAnEarlierVersion: aForm
		without: #(#runModeChoices #agentBlock #agentKindChoices #agentFormSections #agentSectionsPane #shownAgentKindClass).
	self
		asMadeByAnEarlierVersion: aForm configurationPartsField
		without: #(#skillsCaption).
	self asMadeByAnEarlierVersion: aForm request without: #(#agentPartsSetAside).
	aForm request title: 'After the load'.
	aForm request useAgentKindChoice: #codex.
	aForm refresh.
	self assert: (aForm query // #'request-problem') all isEmpty.
	self assert: (aForm query // #create) anyOne isEnabled.
	self assert: aForm request codexAgentKind notNil.
	^ aForm
]

{ #category : 'examples' }
GtLWorkbenchCodeLoadExamples >> aStepOfAnEarlierVersionStillAddsItsEndAction [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 once this code is loaded into a running manager, an operation in flight whose steps the earlier version built, which add their end actions with onEnd: runs those end actions when it ends'>
	| aWorkSession anOperation theEnded |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	theEnded := OrderedCollection new.
	anOperation := aWorkSession newOperation: #stopAgent with: nil.
	anOperation onEnd: [ :anEnded | theEnded add: anEnded ].
	aWorkSession submit: anOperation.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: theEnded asArray equals: {anOperation}.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchCodeLoadExamples >> aWaitAnswersAtOnceAfterAnOperationOfAnEarlierVersion [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 once this code is loaded into a running manager, a wait on a work session that is already in the target state answers at once, also when its last operation ended under the earlier version, which neither noted that its end was told nor made the mutexes of the ends'>
	| aWorkSession anOperation aStatus |
	aWorkSession := GtLWorkbenchScriptingExamples new runningWorkSession.
	anOperation := aWorkSession queue lastOperation.
	self
		asMadeByAnEarlierVersion: anOperation
		without: #(#endTold #endMutex #endObservers #reactionFailures).
	self
		asMadeByAnEarlierVersion: aWorkSession
		without: #(#probesStarted #endsAwaitingAProbe #endsMutex #probeFailure).
	aStatus := GtLWorkbenchScriptingExamples new
			inAProcessOfItsOwn: [ aWorkSession waitUntilState: #running within: 2 seconds ].
	self assert: aStatus state key equals: #running.
	self assert: anOperation isEndTold.
	self assert: aWorkSession followedOperation isNil.
	^ aStatus
]

{ #category : 'support' }
GtLWorkbenchCodeLoadExamples >> asMadeByAnEarlierVersion: anObject without: theSlotNames [
	"As after a load of this code into a running manager: the slots this version added are nil in the objects that existed before."

	theSlotNames do: [ :each | anObject instVarNamed: each put: nil ].
	^ anObject
]
