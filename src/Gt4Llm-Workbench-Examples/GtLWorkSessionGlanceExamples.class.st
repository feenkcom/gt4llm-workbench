"
I test what a user sees of a work session at a glance: its status badge, its row and category in the Sessions list, its header, Overview and playground.

The UI examples host the elements in a scripter as GT hosts them, with the helpers of {{gtClass:GtLWorkbenchScripterExamples}}. They cover:
- every state of the table has its status badge ({{gtClass:GtLStatusBadge}}), and the badge follows the agent and the image ({{gtMethod:GtLWorkSessionGlanceExamples>>#everyStateOfTheTableHasItsBadge}})
- an agent running a question tool shows Asked you, and an unknown liveness is not Not responding
- each status badge has a reserved colour that no session colour comes near ({{gtMethod:GtLWorkSessionGlanceExamples>>#statusBadgesHaveReservedColours}})
- each row of the Sessions list starts with the session's colour bar and shows the badge, and an empty value shows a dash or a phrase, never a blank ({{gtMethod:GtLWorkSessionGlanceExamples>>#sessionsListShowsTheSessionBarAndTheStatusBadge}})
- the categories ({{gtClass:GtLWorkSessionCategories}}) group the rows, a drop moves a session, and the header menu renames and removes a category
- a removed category moves its sessions to Uncategorised, folds survive a rename, and a `categories.json` that does not read keeps the list and is not written over ({{gtMethod:GtLWorkSessionGlanceExamples>>#categoriesAreWorkbenchDataAndARemovedOneMovesItsSessionsToUncategorised}})
- the header has its details expander and no Last answer expander, and says the running tool once
- the header's Lifecycle dropdown has every start and stop in its Start and Stop groups, disables each refused kind, saying why, and previews the plan of an allowed one ({{gtMethod:GtLWorkSessionGlanceExamples>>#lifecycleMenuHasEveryStartAndStopOfTheImageAndTheAgent}})
- the Create plan is a snapshot of its request, inspected from the New session dropdown and run only through the workbench ({{gtMethod:GtLWorkSessionGlanceExamples>>#createPlanIsASnapshotOfItsRequest}})
- the Overview's rows open their objects, an image-only session has no agent rows, and the resume row opens the resume command that runs
- a new session id carries its creation minute ({{gtMethod:GtLWorkSessionGlanceExamples>>#newSessionIdsCarryTheCreationMinute}})
- the playground evaluates in the agent image in the background, keeps a failure as a result, and answers at once for an image that does not respond ({{gtMethod:GtLWorkSessionGlanceExamples>>#playgroundEvaluatesInTheAgentImage}})
"
Class {
	#name : 'GtLWorkSessionGlanceExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Status',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Status'
}

{ #category : 'examples - cards' }
GtLWorkSessionGlanceExamples >> aBackgroundAgentIsFoundWhenItsFileIsWritten [
	"An Agent call run in the background has its result at once (async_launched), and its sub-agent writes its file later. The monitor's tick finds it once it is written, since the stored session reads its sub-agents' files again whenever the names in their folders changed, and announces the activity; the Chat's button says Sub-agent: running until then."

	<gtExample>
	<return: #GtLWorkSession>
	| aWorkSession aFixtures aFile aSubagents theAspects aLabel |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aFixtures := GtLSessionFixtures new.
	aFile := GtLWorkSessionViewsExamples new
			write: {aFixtures
						lineOf: ((aFixtures
								record: 'user'
								uuid: 'u1'
								parent: nil
								message: 'Go.')
								at: 'cwd' put: '/tmp/l';
								yourself).
					aFixtures
						lineOf: ((aFixtures
								record: 'assistant'
								uuid: 'a1'
								parent: 'u1'
								message: nil)
								at: 'message'
									put: (aFixtures
											assistantMessage: 'm1'
											blocks: {(aFixtures toolUse: 'c1' name: 'Agent')
														at: 'input'
															put: (Dictionary new
																	at: 'description' put: 'Find the tests';
																	at: 'run_in_background' put: true;
																	yourself);
														yourself});
								yourself).
					aFixtures
						lineOf: ((aFixtures
								record: 'user'
								uuid: 'r1'
								parent: 'a1'
								message: {aFixtures toolResult: 'c1'})
								at: 'toolUseResult'
									put: (Dictionary new
											at: 'status' put: 'async_launched';
											at: 'agentId' put: 'ag1';
											at: 'isAsync' put: true;
											yourself);
								yourself)}
			intoTranscriptOf: aWorkSession.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aFile fullName;
				yourself).
	aLabel := [ aWorkSession
			readChat: [ GtLSessionChatWorkElement new
					subagentButtonLabelOf: aWorkSession subagentCalls first ] ].
	aWorkSession workbench monitor tick.
	self assert: aLabel value equals: 'Sub-agent: running'.
	aWorkSession workbench monitor tick.
	self assert: aLabel value equals: 'Sub-agent: running'.
	theAspects := OrderedCollection new.
	aWorkSession announcer
		when: GtLWorkSessionChanged
		do: [ :anAnnouncement | theAspects add: anAnnouncement aspect ]
		for: self.
	aSubagents := (aFile parent / aFile basenameWithoutExtension / 'subagents')
			ensureCreateDirectory.
	aSubagents / 'agent-ag1.jsonl'
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: (aFixtures
						lineOf: ((aFixtures
								record: 'user'
								uuid: 'v1'
								parent: nil
								message: 'Find the tests.')
								at: 'isSidechain' put: true;
								at: 'agentId' put: 'ag1';
								yourself));
				lf ].
	aSubagents / 'agent-ag1.meta.json'
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '{"toolUseId":"c1","agentType":"Explore","description":"Find the tests"}' ].
	aWorkSession workbench monitor tick.
	self assert: (theAspects includes: #activity).
	self assert: aLabel value equals: 'Sub-agent'.
	theAspects removeAll.
	aWorkSession workbench monitor tick.
	self assert: theAspects isEmpty.
	aWorkSession announcer unsubscribe: self.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkSessionGlanceExamples >> aChannelCallThatFailsWithoutAMessageSaysWhatFailed [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.9 a call of the control channel that fails in the workbench image with an error without a message text (a ZeroDivide) is a failed result that says which error it was'>
	| aWorkSession aResult |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aResult := aWorkSession imageController controlChannel resultOf: [ 1 / 0 ].
	self assert: aResult isSuccess not.
	self assert: aResult errorText equals: 'ZeroDivide'.
	^ aResult
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> aCollapsedCategoryStaysCollapsedInANewListAndAcrossARename [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.12 the fold is the workbench''s, not one list''s: a list opened later shows the category folded, a rename keeps the fold, and removing the category drops it from categories.json'>
	| aWorkbench aScripter aList |
	aWorkbench := self workbenchWithAParserCategory.
	self assert: (aWorkbench toggleCategory: 'Parser') isNil.
	aScripter := GtLWorkbenchScripterExamples new listScripterOn: aWorkbench.
	aList := GtLWorkbenchScripterExamples new listElementIn: aScripter.
	self
		assert: (aList headers collect: [ :each | each isCollapsedShown ]) asArray
		equals: #(true false).
	self
		assert: (aList rows collect: [ :each | each titleText ]) asArray
		equals: #('Fix the debugger').
	self assert: (aWorkbench renameCategory: 'Parser' to: 'Parsers') isNil.
	self assert: (aWorkbench isCategoryCollapsed: 'Parsers').
	self
		assert: ((self categoriesFileOf: aWorkbench) at: 'collapsed') asArray
		equals: #('Parsers').
	self assert: (aWorkbench removeCategory: 'Parsers') isNil.
	self
		assert: ((self categoriesFileOf: aWorkbench) at: 'collapsed') asArray
		equals: #().
	self assert: (aWorkbench isCategoryCollapsed: 'Parsers') not.
	^ aWorkbench categories
]

{ #category : 'examples' }
GtLWorkSessionGlanceExamples >> aCreatePlanRunsOnlyThroughTheWorkbench [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.8 a Create operation shown as a plan offers no Run of its own (the submissions of a work session cannot add the session to the workbench); its Create plan runs it once, a second Run is refused'>
	| aWorkbench aPlan aSecond |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aPlan := (aWorkbench newRequest
			title: 'Planned first';
			yourself) createPlan.
	self
		assert: (aPlan operation gtRunPlanActionFor: GtPhlowAction noAction) class
		equals: GtPhlowNoAction.
	self assert: aPlan run isDone description: [ aPlan operation summary ].
	self assert: aWorkbench workSessions size equals: 1.
	aSecond := aPlan run.
	self assert: aSecond isRefused.
	self assert: aWorkbench workSessions size equals: 1.
	^ aPlan
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> aMalformedCollapsedReadsAsNothingFolded [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.12 the folds are only state of the Sessions list: a categories.json whose collapsed is null or not a list of names reads with nothing folded and its categories as they are, and the next change writes a list; a malformed categories or assignments still makes the file unreadable, and it is not written over'>
	| aWorkbench aFile aText |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aFile := aWorkbench layout root / 'categories.json'.
	#('null' '"Parser"' '["Parser", 1]')
		do: [ :aValue | 
			aFile
				ensureDelete;
				writeStreamDo: [ :aStream | 
					aStream
						nextPutAll: '{"formatVersion": 1, "categories": ["Parser"], "assignments": {}, "collapsed": '
								, aValue , '}' ].
			self assert: aWorkbench categories readProblem isNil.
			self assert: aWorkbench categories names asArray equals: #('Parser').
			self assert: aWorkbench categories collapsedNames isEmpty ].
	self assert: (aWorkbench toggleCategory: 'Parser') isNil.
	self
		assert: ((self categoriesFileOf: aWorkbench) at: 'collapsed') asArray
		equals: #('Parser').
	aText := '{"formatVersion": 1, "categories": "Parser", "assignments": {}, "collapsed": []}'.
	aFile
		ensureDelete;
		writeStreamDo: [ :aStream | aStream nextPutAll: aText ].
	self
		assert: (aWorkbench categories readProblem
				includesSubstring: '"categories" is not a list of names').
	self
		assert: ((aWorkbench toggleCategory: 'Uncategorised')
				includesSubstring: 'categories.json unreadable').
	self assert: (aWorkbench addCategory: 'Memory') notNil.
	self assert: aFile contents equals: aText.
	^ aWorkbench categories
]

{ #category : 'examples' }
GtLWorkSessionGlanceExamples >> aQuestionToolIsAskedYou [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 an agent that runs a question tool (AskUserQuestion, from the transcript) asked the user, not working'>
	| aWorkSession anActivity |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anActivity := GtLAgentActivity new.
	anActivity noteToolStarted: 'AskUserQuestion' id: 'q1'.
	self
		assert: (GtLStatusBadge fromStatus: aWorkSession status activity: anActivity) key
		equals: #asked.
	anActivity
		noteToolEndedOf: 'q1';
		noteToolStarted: 'Bash' id: 'b1'.
	self
		assert: (GtLStatusBadge fromStatus: aWorkSession status activity: anActivity) key
		equals: #working.
	^ GtLStatusBadge fromStatus: aWorkSession status activity: anActivity
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> aRepairedCategoriesFileShowsItsOwnFolds [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.12 while categories.json cannot be read, the lease holder folds in memory; once the file is repaired, the list shows the file''s folds again'>
	| aWorkbench aFile aGood |
	aWorkbench := self workbenchWithAParserCategory.
	aFile := aWorkbench layout root / 'categories.json'.
	aGood := aFile contents.
	aFile
		ensureDelete;
		writeStreamDo: [ :aStream | aStream nextPutAll: '{ torn' ].
	self assert: (aWorkbench foldCategory: 'Uncategorised' collapsed: true) notNil.
	self assert: (aWorkbench isCategoryCollapsed: 'Uncategorised').
	aFile
		ensureDelete;
		writeStreamDo: [ :aStream | aStream nextPutAll: aGood ].
	self assert: (aWorkbench isCategoryCollapsed: 'Uncategorised') not.
	self assert: aWorkbench categories collapsedNames isEmpty.
	^ aWorkbench categories
]

{ #category : 'examples - cards' }
GtLWorkSessionGlanceExamples >> aRunningWorkflowIsCountedAsItsAgentsFilesShow [
	"While a Workflow call runs, its agents write their files and the transcript waits: each tick of the monitor reads the sub-agents' files again, outside the chat's lock, and announces the activity when they changed, so that the Subagents card counts the agents found so far. Once the call has its result and nothing runs, the files are not read again: a refresh of the card reads no file."

	<gtExample>
	<return: #GtLWorkSession>
	| aWorkSession aSource theLines aFile aRun theAspects |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aSource := GtLTranscriptExamples new workflowSubagentFile.
	theLines := aSource contents lines.
	aFile := GtLWorkSessionViewsExamples new
			write: (theLines first: 2)
			intoTranscriptOf: aWorkSession.
	aSource parent / aSource basenameWithoutExtension
		copyAllTo: aFile parent / aFile basenameWithoutExtension.
	aRun := aFile parent / aFile basenameWithoutExtension / 'subagents'
			/ 'workflows' / 'run1'.
	(aRun / 'agent-wb.jsonl') ensureDelete.
	(aRun / 'agent-wb.meta.json') ensureDelete.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aFile fullName;
				yourself).
	aWorkSession workbench monitor tick.
	self
		assert: (GtLWorkSessionCard subagentsCardFor: aWorkSession) figure
		equals: '1'.
	self
		assert: (GtLWorkSessionCard subagentsCardFor: aWorkSession) detail
		equals: 'Check the docs.'.
	theAspects := OrderedCollection new.
	aWorkSession announcer
		when: GtLWorkSessionChanged
		do: [ :anAnnouncement | theAspects add: anAnnouncement aspect ]
		for: self.
	#('agent-wb.jsonl' 'agent-wb.meta.json')
		do: [ :aName | 
			aSource parent / aSource basenameWithoutExtension / 'subagents' / 'workflows'
				/ 'run1' / aName copyTo: aRun / aName ].
	aWorkSession workbench monitor tick.
	self assert: (theAspects includes: #activity).
	self
		assert: (GtLWorkSessionCard subagentsCardFor: aWorkSession) figure
		equals: '2'.
	GtLWorkSessionViewsExamples new
		write: {theLines third}
		intoTranscriptOf: aWorkSession.
	aWorkSession workbench monitor tick.
	aRun deleteAll.
	self
		assert: (GtLWorkSessionCard subagentsCardFor: aWorkSession) figure
		equals: '2'.
	self
		assert: (GtLWorkSessionCard subagentsCardFor: aWorkSession) detail
		equals: 'Check the docs., Check the tests.'.
	aWorkSession announcer unsubscribe: self.
	^ aWorkSession
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> aSessionDroppedOnACollapsedCategoryMovesThere [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.12 a folded category header is still a drop target: a session dragged onto it moves there, its count goes up and no row of it appears'>
	| aWorkbench aScripter aList aDebugger |
	aWorkbench := self workbenchWithAParserCategory.
	aDebugger := aWorkbench workSessions first.
	self assert: (aWorkbench toggleCategory: 'Parser') isNil.
	aScripter := GtLWorkbenchScripterExamples new listScripterOn: aWorkbench.
	aList := GtLWorkbenchScripterExamples new listElementIn: aScripter.
	self
		drag: aDebugger
		onto: 'Parser'
		in: aList
		with: aScripter.
	self assert: (aWorkbench categories categoryOf: aDebugger) equals: 'Parser'.
	self
		assert: (aList headers collect: [ :each | each categoryText ]) asArray
		equals: #('Parser (2)' 'Uncategorised (0)').
	self assert: aList rows isEmpty.
	^ aScripter
]

{ #category : 'examples - cards' }
GtLWorkSessionGlanceExamples >> aSubagentCallSaysWhatItGaveItsSubagent [
	"A sub-agent call is labelled, in the Subagents card and its Timeline lane, by the description of its input, else by the first line of its prompt, else by its tool."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.10 the Subagents card names what each sub-agent was given to do'>
	<return: #Array>
	| aCallOf theCalls |
	aCallOf := [ :anInput | 
		GtLImageToolCallExamples new
			chatToolCallOf: (Dictionary new
					at: 'name' put: 'Task';
					at: 'input' put: anInput;
					yourself)
			at: DateAndTime now ].
	theCalls := {aCallOf
				value: (Dictionary new
						at: 'description' put: 'Find the tests';
						at: 'prompt' put: 'Look for the tests.';
						yourself).
			aCallOf
				value: (Dictionary new
						at: 'prompt'
							put: 'Inline the method.
Keep its comment.';
						yourself).
			aCallOf value: Dictionary new}.
	self
		assert: (theCalls collect: [ :each | each subagentTasks first ])
		equals: #('Find the tests' 'Inline the method.' 'Task').
	^ theCalls
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> aWorkbenchImageThatMayWriteAgainShowsTheFoldsOfTheFile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.12 agent-workbench/rule-3 the folds a workbench image keeps in memory count only while it may not write categories.json: once it takes the lease over, its list and its Categories view show the file''s folds, and a click sets the fold the list shows, never the opposite of the file''s'>
	| aFirst aSecond aScripter aList |
	aFirst := self workbenchWithAParserCategory.
	self assert: aFirst lease acquire.
	aSecond := GtLWorkbenchExamples new secondWorkbenchImageOn: aFirst.
	self assert: aSecond lease acquire not.
	aSecond catalog scan.
	aScripter := GtLWorkbenchScripterExamples new listScripterOn: aSecond.
	aList := GtLWorkbenchScripterExamples new listElementIn: aScripter.
	self
		click: [ (self headerOf: 'Parser' in: aList) toggleElement ]
		labelled: 'Fold Parser in the second workbench image'
		in: aScripter.
	self assert: (self headerOf: 'Parser' in: aList) isCollapsedShown.
	self assert: (aSecond categories isCollapsed: 'Parser').
	self assert: (aFirst categories isCollapsed: 'Parser') not.
	aFirst lease release.
	self assert: aSecond lease acquire.
	aScripter pulseUntilReady.
	self assert: (self headerOf: 'Parser' in: aList) isCollapsedShown not.
	self assert: (aSecond categories isCollapsed: 'Parser') not.
	self
		click: [ (self headerOf: 'Parser' in: aList) nameElement ]
		labelled: 'Fold Parser, now in the file'
		in: aScripter.
	self assert: (self headerOf: 'Parser' in: aList) isCollapsedShown.
	self assert: (aSecond foldCategory: 'Parser' collapsed: true) isNil.
	self
		assert: ((self categoriesFileOf: aSecond) at: 'collapsed') asArray
		equals: #('Parser').
	aSecond lease release.
	^ aScripter
]

{ #category : 'examples - cards' }
GtLWorkSessionGlanceExamples >> aWorkflowsSubagentsAreCountedAndNamedOnTheCardAndTheTimeline [
	"A Workflow call starts several sub-agents: the Subagents card counts each of them, as it counts one for an Agent or Task call, and names each by what it was given to do; the Timeline has a lane for each, and the work session's row counts them."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.10 the Subagents card names what each sub-agent was given to do'>
	<return: #GtLWorkSession>
	| aWorkSession aSource aFile aCard theLanes |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aSource := GtLTranscriptExamples new workflowSubagentFile.
	aFile := GtLWorkSessionViewsExamples new
			write: aSource contents lines
			intoTranscriptOf: aWorkSession.
	aSource parent / aSource basenameWithoutExtension
		copyAllTo: aFile parent / aFile basenameWithoutExtension.
	GtLWorkbenchExamples new
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aFile fullName;
				yourself).
	aWorkSession workbench monitor tick.
	aCard := GtLWorkSessionCard subagentsCardFor: aWorkSession.
	self assert: aCard figure equals: '2'.
	self assert: aCard detail equals: 'Check the docs., Check the tests.'.
	theLanes := (GtLWorkSessionTimeline of: aWorkSession) lanes
			select: [ :each | each label beginsWith: 'subagent: ' ].
	self
		assert: (theLanes collect: [ :each | each label ]) asArray
		equals: #('subagent: Check the docs.' 'subagent: Check the tests.').
	self assert: aWorkSession subagentTasks size equals: 2.
	^ aWorkSession
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> addCategory: aName in: aScripter [
	(aScripter space root query // #'category-name-editor') isEmpty
		ifTrue: [ aScripter
				clickStep: [ :s | 
					s
						label: 'Open Add a category';
						id: #'category-new' ] ].
	aScripter
		doStep: [ :s | 
			s
				label: 'Name the category ' , aName;
				block: [ (aScripter space root query // #'category-name-editor') anyOne text: aName ] ].
	aScripter
		clickStep: [ :s | 
			s
				label: 'Add';
				onSpaceRoot;
				id: #'category-add' ].
	aScripter pulseUntilReady
]

{ #category : 'examples' }
GtLWorkSessionGlanceExamples >> anEvaluationThatFailsWithoutAMessageSaysWhatFailed [
	"An error while the workbench image asks the agent image (here a ZeroDivide, whose message text is empty) is the evaluation's failed result, by the error's description."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.9 an evaluation that fails in the workbench image with an error without a message text (a ZeroDivide) says which error it was'>
	| aWorkSession anEvaluation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession system host processes
		answer: [ :aSource | 1 / 0 ]
		toEvaluationsIncluding: '3 + 4'.
	anEvaluation := (GtLImageEvaluation workSession: aWorkSession source: '3 + 4')
			start.
	self assert: anEvaluation result isSuccess not.
	self assert: (anEvaluation result errorText includesSubstring: 'ZeroDivide').
	^ anEvaluation
]

{ #category : 'examples' }
GtLWorkSessionGlanceExamples >> anEvaluationWhoseEndBlockFailsEndsOnce [
	"The answer of an evaluation is a GT promise settled once: a then: block that fails runs once, the evaluation keeps the agent image's answer, and the block's error is its end problem, which its Result view shows."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.9 an evaluation ends once: an end block that fails runs once, the evaluation keeps the answer of the agent image, and the error of the end block is shown on the evaluation'>
	| aWorkSession theCalls anEvaluation theRows |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession system host processes
		answer: [ :aSource | 7 ]
		toEvaluationsIncluding: '3 + 4'.
	theCalls := OrderedCollection new.
	anEvaluation := (GtLImageEvaluation workSession: aWorkSession source: '3 + 4')
			start.
	anEvaluation
		then: [ :each | 
			theCalls add: each result.
			1 / 0 ].
	self assert: theCalls size equals: 1.
	self assert: anEvaluation promise isFulfilled.
	self assert: anEvaluation result isSuccess.
	self assert: anEvaluation object equals: 7.
	self assert: anEvaluation endProblem equals: 'the end block failed: ZeroDivide'.
	theRows := (anEvaluation gtResultFor: GtPhlowEmptyView new)
			itemsProviderComputation value.
	self
		assert: theRows last
		equals: 'End block' -> 'the end block failed: ZeroDivide'.
	^ anEvaluation
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> categoriesAreWorkbenchDataAndARemovedOneMovesItsSessionsToUncategorised [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.12 categories are workbench data in categories.json at the workbench root, written only by the workbench image''s workbench: the user adds, renames and removes categories and puts sessions into them; a removed category moves its sessions to Uncategorised'>
	| aWorkbench aDebugger aParser theGroups aJson |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aDebugger := aWorkbench workSessions first.
	aParser := aWorkbench workSessions second.
	self
		assert: (aWorkbench categories groupsOf: aWorkbench workSessions)
		equals: {'Uncategorised' -> aWorkbench workSessions asArray}.
	aWorkbench addCategory: 'Debugger'.
	aWorkbench addCategory: 'Parsing'.
	aWorkbench put: aDebugger intoCategory: 'Debugger'.
	aWorkbench put: aParser intoCategory: 'Parsing'.
	aWorkbench renameCategory: 'Parsing' to: 'Parser'.
	theGroups := aWorkbench categories groupsOf: aWorkbench workSessions.
	self
		assert: theGroups
		equals: {'Debugger' -> {aDebugger}.
				'Parser' -> {aParser}.
				'Uncategorised' -> #()}.
	aJson := GtLCanonicalJson readFile: aWorkbench layout root / 'categories.json'.
	self assert: (aJson at: 'categories') asArray equals: #('Debugger' 'Parser').
	self assert: ((aJson at: 'assignments') at: aParser name) equals: 'Parser'.
	self assert: (aWorkbench categories problemsWithName: 'Uncategorised') notEmpty.
	self assert: (aWorkbench categories problemsWithName: 'Parser') notEmpty.
	aWorkbench removeCategory: 'Debugger'.
	self
		assert: (aWorkbench categories groupsOf: aWorkbench workSessions)
		equals: {'Parser' -> {aParser}.
				'Uncategorised' -> {aDebugger}}.
	^ aWorkbench categories
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> categoriesFileOf: aWorkbench [
	^ GtLCanonicalJson readFile: aWorkbench layout root / 'categories.json'
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> categoriesFileWithoutCollapsedReadsAllExpanded [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.12 agent-workbench/request-9.10 collapsed is an additive key of categories.json format 1: a file without it, with or without formatVersion, has every category open; the first fold adds it and keeps the file''s other keys'>
	| aWorkbench aFile aJson |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aFile := aWorkbench layout root / 'categories.json'.
	GtLCanonicalJson
		write: (OrderedDictionary new
				at: 'categories' put: #('Parser');
				at: 'assignments' put: Dictionary new;
				at: 'fromANewerWorkbenchImage' put: 'kept';
				yourself)
		toFile: aFile.
	self assert: aWorkbench categories collapsedNames isEmpty.
	self assert: (aWorkbench toggleCategory: 'Parser') isNil.
	aJson := self categoriesFileOf: aWorkbench.
	self assert: (aJson at: 'formatVersion') equals: 1.
	self assert: (aJson at: 'collapsed') asArray equals: #('Parser').
	self assert: (aJson at: 'fromANewerWorkbenchImage') equals: 'kept'.
	^ aWorkbench categories
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> categoryHeaderMenuRenamesAndRemovesItsCategory [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.12 a category header''s menu renames its category (its sessions stay in it) and removes it (its sessions go to Uncategorised); Uncategorised has no menu'>
	| aScripter aList aWorkbench |
	aScripter := self sessionsListIsGroupedByCategoryAndADropMovesASession.
	aList := (aScripter element query // GtLWorkbenchListElement) anyOne.
	aWorkbench := aList workbench.
	self
		assert: (aList headers collect: [ :each | (each query // #'category-edit') isNotEmpty ])
				asArray
		equals: #(true false).
	self
		editCategoryIn: aScripter
		typing: 'Parsers'
		clicking: #'category-rename'.
	self assert: aWorkbench categories names asArray equals: #('Parsers').
	self
		assert: (aList headers collect: [ :each | each categoryText ]) asArray
		equals: #('Parsers (1)' 'Uncategorised (1)').
	self
		editCategoryIn: aScripter
		typing: 'Parsers'
		clicking: #'category-remove'.
	self assert: aWorkbench categories names isEmpty.
	self
		assert: (aList headers collect: [ :each | each categoryText ]) asArray
		equals: #('Uncategorised (2)').
	^ aScripter
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> categoryTriangleCollapsesAndExpandsItsSessions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.12 a category of the Sessions list folds and unfolds by a click on its triangle or on its name: a folded one shows its header with the count of all its sessions and no rows, and the fold is written into categories.json'>
	| aWorkbench aScripter aList |
	aWorkbench := self workbenchWithAParserCategory.
	aScripter := GtLWorkbenchScripterExamples new listScripterOn: aWorkbench.
	aList := GtLWorkbenchScripterExamples new listElementIn: aScripter.
	self
		assert: (aList rows collect: [ :each | each titleText ]) asArray
		equals: #('Review the parser' 'Fix the debugger').
	self
		click: [ (self headerOf: 'Parser' in: aList) toggleElement ]
		labelled: 'Fold Parser by its triangle'
		in: aScripter.
	self
		assert: (aList rows collect: [ :each | each titleText ]) asArray
		equals: #('Fix the debugger').
	self
		assert: (aList headers collect: [ :each | each categoryText ]) asArray
		equals: #('Parser (1)' 'Uncategorised (1)').
	self
		assert: (aList headers collect: [ :each | each isCollapsedShown ]) asArray
		equals: #(true false).
	self
		assert: ((self categoriesFileOf: aWorkbench) at: 'collapsed') asArray
		equals: #('Parser').
	self
		click: [ (self headerOf: 'Parser' in: aList) nameElement ]
		labelled: 'Unfold Parser by its name'
		in: aScripter.
	self
		assert: (aList rows collect: [ :each | each titleText ]) asArray
		equals: #('Review the parser' 'Fix the debugger').
	self
		assert: ((self categoriesFileOf: aWorkbench) at: 'collapsed') asArray
		equals: #().
	self
		click: [ (self headerOf: 'Uncategorised' in: aList) toggleElement ]
		labelled: 'Fold Uncategorised'
		in: aScripter.
	self
		assert: (aList rows collect: [ :each | each titleText ]) asArray
		equals: #('Review the parser').
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> click: anElementBlock labelled: aString in: aScripter [
	aScripter
		clickStep: [ :s | 
			s
				label: aString;
				onChildFromBlock: [ :aRoot | anElementBlock value ] ].
	aScripter pulseUntilReady
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> collapsedNamesOfRemovedCategoriesAreIgnored [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.12 a folded name whose category is gone (another writer removed it and kept the key) is ignored, and dropped at the next write'>
	| aWorkbench aJson |
	aWorkbench := self workbenchWithAParserCategory.
	aJson := self categoriesFileOf: aWorkbench.
	GtLCanonicalJson
		write: (aJson
				at: 'collapsed' put: #('Gone' 'Parser');
				yourself)
		toFile: aWorkbench layout root / 'categories.json'.
	self assert: aWorkbench categories collapsedNames equals: #('Parser').
	self assert: (aWorkbench addCategory: 'Memory') isNil.
	self
		assert: ((self categoriesFileOf: aWorkbench) at: 'collapsed') asArray
		equals: #('Parser').
	^ aWorkbench categories
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> collapsingKeepsTheSelectedSessionSelected [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.12 the list selects by work session, not by index: folding a category above the selected session keeps that session selected and opens nothing; folding its own category deselects it'>
	| aWorkbench aScripter aList aDebugger aTool |
	aWorkbench := self workbenchWithAParserCategory.
	aDebugger := aWorkbench workSessions first.
	aScripter := GtLWorkbenchScripterExamples new listScripterOn: aWorkbench.
	aList := GtLWorkbenchScripterExamples new listElementIn: aScripter.
	self
		click: [ aList rows detect: [ :each | each workSession == aDebugger ] ]
		labelled: 'Open Fix the debugger'
		in: aScripter.
	self assert: aScripter element pages size equals: 2.
	aTool := (aScripter element query // GtLWorkSessionToolElement) anyOne.
	self
		click: [ (self headerOf: 'Parser' in: aList) toggleElement ]
		labelled: 'Fold Parser, above the selected session'
		in: aScripter.
	self assert: aList selectedWorkSession == aDebugger.
	self
		assert: (aScripter element query // GtLWorkSessionToolElement) anyOne == aTool.
	self
		assert: (aList selectedRows collect: [ :each | each titleText ]) asArray
		equals: #('Fix the debugger').
	self assert: aScripter element pages size equals: 2.
	self
		click: [ (self headerOf: 'Uncategorised' in: aList) toggleElement ]
		labelled: 'Fold Uncategorised, the selected session''s category'
		in: aScripter.
	self assert: aList selectedWorkSession isNil.
	self assert: aScripter element pages size equals: 2.
	^ aScripter
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> corruptCategoriesFileKeepsTheListAndIsNotOverwritten [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.12 a categories.json that cannot be read leaves every session in Uncategorised, says why above the Sessions list, and is never written over: adding a category is refused with that reason'>
	| aWorkbench aFile aTornText aScripter aList |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aFile := aWorkbench layout root / 'categories.json'.
	aTornText := '{"categories": ["A", '.
	aFile writeStreamDo: [ :aStream | aStream nextPutAll: aTornText ].
	aScripter := GtLWorkbenchScripterExamples new listScripterOn: aWorkbench.
	aList := GtLWorkbenchScripterExamples new listElementIn: aScripter.
	self
		assert: (aList headers collect: [ :each | each categoryText ]) asArray
		equals: #('Uncategorised (2)').
	self
		assert: (aList categoriesProblemText includesSubstring: 'categories.json unreadable').
	self addCategory: 'A' in: aScripter.
	self
		assert: ((aScripter space root query // GtLWorkSessionCategoryEditorElement) anyOne
				problemText includesSubstring: 'categories.json unreadable').
	self assert: aFile contents equals: aTornText.
	^ aScripter
]

{ #category : 'examples - create plan' }
GtLWorkSessionGlanceExamples >> createPlanIsASnapshotOfItsRequest [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.8 agent-workbench/rule-21 the Create plan is a snapshot of its request: its Spec tab shows the spec its operation will persist and its Problems the problems found when it was built; after the request changes, Problems says the plan is stale and Run refuses it and creates nothing'>
	| aRequest aPlan aPlannedSpec anOperation |
	aRequest := GtLWorkbenchExamples new request.
	aPlan := aRequest createPlan.
	aPlannedSpec := aPlan operation workSession spec asDictionary.
	aRequest
		profile: (aRequest workbench profiles detect: [ :each | each name = 'Image only' ]).
	self assert: aRequest spec asDictionary ~= aPlannedSpec.
	self assert: aPlan plannedSpec asDictionary equals: aPlannedSpec.
	self
		assert: (aPlan problems collect: [ :each | each text ]) asArray
		equals: {aPlan staleReason}.
	anOperation := aPlan run.
	self assert: anOperation isRefused.
	self
		assert: (anOperation summary
				includesSubstring: 'the request changed after this plan was built').
	self assert: aRequest workbench workSessions isEmpty.
	^ aPlan
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> deletingWhileTheUserChangesCategoriesLosesNoChange [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.12 a change of the categories reads categories.json, changes it and writes it as one step: Delete, which forgets the session''s category from a background process, and a category the user adds meanwhile are both kept'>
	| aWorkbench aParserSession isInside mayGoOn theDone aUserOutcome aDelete isGoneMeanwhile aCategoryMeanwhile |
	aWorkbench := self workbenchWithAParserCategory.
	aParserSession := aWorkbench workSessions second.
	self assert: aParserSession stopAgent isDone.
	self assert: aParserSession stopImage isDone.
	isInside := Semaphore new.
	mayGoOn := Semaphore new.
	theDone := Semaphore new.
	[ aUserOutcome := aWorkbench
			changeCategories: [ :theCategories | 
				isInside signal.
				mayGoOn wait.
				theCategories add: 'Memory' ].
	theDone signal ] fork.
	isInside wait.
	[ aDelete := aParserSession delete.
	theDone signal ] fork.
	(GtLConditionPoller new pollInterval: 10 milliSeconds; yourself)
		waitUntil: [ (aWorkbench workSessions includes: aParserSession) not ]
		timeout: 5 seconds.
	isGoneMeanwhile := (aWorkbench workSessions includes: aParserSession) not.
	aCategoryMeanwhile := aWorkbench categories categoryOf: aParserSession.
	mayGoOn signal.
	2 timesRepeat: [ self assert: (theDone waitTimeoutMilliseconds: 5000) not ].
	self assert: isGoneMeanwhile.
	self assert: aCategoryMeanwhile equals: 'Parser'.
	self assert: aUserOutcome isNil.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: aWorkbench categories names asArray equals: #('Parser' 'Memory').
	self
		assert: (aWorkbench categories categoryOf: aParserSession)
		equals: GtLWorkSessionCategories uncategorised.
	^ aWorkbench categories
]

{ #category : 'support' }
GtLWorkSessionGlanceExamples >> distanceFrom: aColor to: anotherColor [
	"Euclidean, in 0-255 units per channel."

	^ ((aColor red - anotherColor red) squared
		+ (aColor green - anotherColor green) squared
		+ (aColor blue - anotherColor blue) squared) sqrt * 255
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> drag: aWorkSession onto: aCategory in: aList with: aScripter [
	| aRowBlock aDelta |
	aRowBlock := [ aList rows detect: [ :each | each workSession == aWorkSession ] ].
	aDelta := (aList headers detect: [ :each | each category = aCategory ]) bounds
			inSpace center - aRowBlock value bounds inSpace center.
	(aScripter mouseDragBy: aDelta)
		label: 'Drag ' , aWorkSession title , ' onto ' , aCategory;
		onChildFromBlock: [ :anElement | aRowBlock value ];
		play.
	aScripter pulseUntilReady
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> editCategoryIn: aScripter typing: aName clicking: aButtonId [
	aScripter
		clickStep: [ :s | 
			s
				label: 'Open the category menu';
				id: #'category-edit' ].
	aScripter
		doStep: [ :s | 
			s
				label: 'Type ' , aName;
				block: [ (aScripter space root query // #'category-name-editor') anyOne text: aName ] ].
	aScripter
		clickStep: [ :s | 
			s
				label: 'Click ' , aButtonId;
				onSpaceRoot;
				id: aButtonId ].
	aScripter pulseUntilReady
]

{ #category : 'examples' }
GtLWorkSessionGlanceExamples >> emptyValuesShowADashOrAPhrase [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.7 a value the views have nothing for shows a dash or a phrase, never a blank: the Now of a session whose agent has not started a turn, the Table''s activity columns before an activity, any Overview or Details row without a text'>
	| aStopped |
	aStopped := GtLWorkbenchExamples new stoppedWorkSession.
	self assert: aStopped nowText isEmpty.
	self assert: aStopped nowDisplayText equals: '—'.
	self
		assert: (GtLWorkbenchExamples new tableCell: 'Output tokens' of: aStopped)
		equals: '—'.
	self
		assert: (GtLWorkSessionOverviewRow
				label: 'Title'
				text: ''
				object: [ nil ]) displayText
		equals: '—'.
	^ aStopped
]

{ #category : 'examples - status badge' }
GtLWorkSessionGlanceExamples >> everyStateOfTheTableHasItsBadge [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 every state of the state table has its badge: Starting its own, the problem states Failed, Incomplete its own amber badge, Not responding its own, a live image the agent''s badge, Stopped grey; a crash is Failed with the crash reason, a quit by itself stays Stopped'>
	| aWorkSession theLiveStates theExpected theBadges |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	theLiveStates := #(#busy #descriptorProblem #starting #startupFailed #unresponsive #running #adopted).
	theExpected := Dictionary new
			at: #busy put: #busy;
			at: #descriptorProblem put: #failed;
			at: #starting put: #starting;
			at: #startupFailed put: #failed;
			at: #unresponsive put: #notResponding;
			at: #running put: #working;
			at: #adopted put: #working;
			at: #incomplete put: #incomplete;
			at: #conflict put: #failed;
			at: #imageDownAgentAlive put: #failed;
			at: #stopped put: #stopped;
			yourself.
	theBadges := theExpected keys
			collect: [ :aKey | 
				aKey
					-> (self
							glanceOf: aWorkSession
							inState: aKey
							imageAlive: (theLiveStates includes: aKey)
							changing: [ :theFacts |  ]) key ].
	self assert: theBadges asDictionary equals: theExpected.
	self
		assert: (GtLWorkSessionState all collect: [ :each | each key ]) asSet
		equals: (theExpected keys asSet
				add: #unknown;
				add: #deleted;
				yourself).
	self
		assert: (self
				glanceOf: aWorkSession
				inState: #stopped
				imageAlive: false
				changing: [ :theFacts | 
					theFacts
						crash: (GtLImageCrash new
								setIdentity: nil
								noticedAt: nil
								reports: #()
								logTail: #()) ]) key
		equals: #failed.
	self
		assert: (self
				glanceOf: aWorkSession
				inState: #stopped
				imageAlive: false
				changing: [ :theFacts | theFacts crash: (GtLImageQuit of: nil at: nil) ])
				key
		equals: #stopped.
	^ theBadges
]

{ #category : 'support' }
GtLWorkSessionGlanceExamples >> glanceOf: aWorkSession inState: aStateKey imageAlive: isAlive changing: aBlock [
	"The badge of a status in the state aStateKey, its probe that of aWorkSession with the image alive or not, changed by aBlock."

	| theProbe aStatus |
	theProbe := aWorkSession latestProbe copy
			imageAlive: isAlive;
			yourself.
	aBlock value: theProbe.
	aStatus := GtLWorkSessionStatus
			probe: theProbe
			busy: (aStateKey = #busy
					ifTrue: [ aWorkSession newOperation: #stopImage with: nil ])
			capabilities: aWorkSession capabilities
			registry: aWorkSession workbench registry.
	aStatus
		state: (GtLWorkSessionState perform: aStateKey)
		reason: 'the reason of ' , aStateKey.
	^ GtLStatusBadge fromStatus: aStatus activity: aWorkSession activity
]

{ #category : 'support' }
GtLWorkSessionGlanceExamples >> glanceOf: aWorkSession withEvent: aKind [
	"The status badge the work session would show after its agent reported an event of aKind."

	| theProbe |
	theProbe := aWorkSession latestProbe
			withLatestAgentEvent: (GtLAgentEvent
					launchId: 'launch-1'
					kind: aKind
					time: aWorkSession now).
	^ GtLStatusBadge
		fromStatus: (GtLWorkSessionStatus
				probe: theProbe
				busy: nil
				capabilities: aWorkSession capabilities
				registry: aWorkSession workbench registry)
		activity: aWorkSession activity
]

{ #category : 'examples' }
GtLWorkSessionGlanceExamples >> headerDetailsExpandToRowsThatOpenTheirObjects [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 the details expander shows, expanded, the image, the agent, what it does now, the ports, the installation, the agent folder, the conversation and the session folder, while the header line keeps the state; a click on a row opens its object'>
	| aWorkSession aScripter aHeader |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aScripter := GtLWorkbenchScripterExamples new toolOn: aWorkSession.
	aHeader := GtLWorkbenchScripterExamples new headerIn: aScripter.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Expand the details';
				id: #'header-details' ].
	aScripter pulseUntilReady.
	self assert: aHeader details isExpanded.
	self
		assert: aHeader details rowNames asArray
		equals: #('Image' 'Agent' 'Now' 'Ports' 'Installation' 'Agent folder' 'Conversation' 'Session folder').
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the conversation';
				id: #'header-detail-Conversation' ].
	aScripter pulseUntilReady.
	self assert: aScripter element pages size equals: 2.
	self
		assert: (aScripter element pages last contentElement query // GtInspector) anyOne
				objectHolder object == aWorkSession agent currentConversation.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkSessionGlanceExamples >> headerHasNoLastAnswerExpander [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 agent-workbench/request-6.7 the header has no Last answer expander and no prompt bar: its expanders are the details and the agent session''s properties, and the chat composer is there, its input visible, when the tool opens'>
	| aWorkSession aScripter aHeader |
	aWorkSession := GtLWorkSessionViewsExamples new workSessionWithThreeTurns.
	aScripter := GtLWorkbenchScripterExamples new toolOn: aWorkSession.
	aHeader := GtLWorkbenchScripterExamples new headerIn: aScripter.
	self
		assert: (aHeader query // BrExpander) all asArray
		equals: {aHeader details.
				aHeader agentProperties}.
	self assert: (aScripter element query // #'chat-composer') all size equals: 1.
	self assert: (aScripter element query // #'chat-input') anyOne isVisibleInSpace.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> headerOf: aCategory in: aList [
	^ aList headers detect: [ :each | each category = aCategory ]
]

{ #category : 'examples' }
GtLWorkSessionGlanceExamples >> headerSaysTheRunningToolOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.15 the header says the running tool once: beside the badge, not again in the collapsed Details line'>
	| aWorkSession aDetails |
	aWorkSession := GtLWorkbenchExamples new workSessionWithConversation.
	self
		assert: aWorkSession statusBadge reason
		equals: 'running gt-image: examplesInClassesRun'.
	aDetails := GtLWorkSessionDetailsExpander new workSession: aWorkSession.
	self
		assert: (aDetails summaryText includesSubstring: 'examplesInClassesRun') not.
	^ aDetails
]

{ #category : 'examples' }
GtLWorkSessionGlanceExamples >> lifecycleDropdownShowsEveryLifecycleKindAndDisablesTheRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.7 the Lifecycle dropdown of the header (menuItemsForObject:fromTarget:) lists every kind of its groups (Start, Stop, Processes, Installation and Removal); a refused one is a disabled item with a few words why beside it'>
	| aWorkSession aScripter aHeader theEnabled theTexts |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aScripter := GtLWorkbenchScripterExamples new toolOn: aWorkSession.
	aHeader := GtLWorkbenchScripterExamples new headerIn: aScripter.
	self assert: (aHeader toolbarIds includes: #stopImage) not.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the Lifecycle dropdown';
				id: #'work-session-lifecycle' ].
	theEnabled := Dictionary new.
	theTexts := Dictionary new.
	aScripter space root
		allChildrenBreadthFirstDo: [ :each | 
			(each id isNotNil
				and: [ each id asSymbol asString beginsWith: 'work-session-action-' ])
				ifTrue: [ theEnabled at: each id asSymbol put: each isEnabled.
					theTexts
						at: each id asSymbol
						put: (' '
								join: ((each query // BrLabel) all collect: [ :aLabel | aLabel text asString ])) ] ].
	self
		assert: theEnabled keys asSet
		equals: (aWorkSession lifecycleMenuItems collect: [ :each | each menuItemId ]) asSet.
	self assert: (theEnabled at: #'work-session-action-stopImage').
	self assert: (theEnabled at: #'work-session-action-startImage') not.
	self assert: (theEnabled at: #'work-session-action-delete') not.
	self
		assert: ((theTexts at: #'work-session-action-delete')
				includesSubstring: 'not while Running').
	self
		assert: ((theTexts at: #'work-session-action-stopImage') includesSubstring: 'while') not.
	self
		assert: ((aWorkSession lifecycleMenuItems detect: [ :each | each key = #delete ])
				refusalReason includesSubstring: 'Running').
	^ theTexts
]

{ #category : 'examples' }
GtLWorkSessionGlanceExamples >> lifecycleMenuHasEveryStartAndStopOfTheImageAndTheAgent [
	"The Lifecycle menu of a running work session whose image does not respond: the Start and Stop groups hold every start and stop of the image and of the agent. The submenu of Stop image shows the summary of its plan, whose steps say it quits without saving; Stop without saving keeps the unsaved work."

	<gtExample>
	<return: #OrderedDictionary>
	<gtLRequirement: 'agent-workbench/request-4.7 the Lifecycle menu groups its kinds as Start, Stop, Processes, Installation and Removal, with every start and stop of the image and of the agent; an item''s submenu shows its label, its description and a summary of its plan, so Stop on an image that does not respond plans to quit without saving, and Stop without saving keeps the unsaved work'>
	| aWorkSession theResilience aScripter theGroups aSubmenu theSteps |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	theResilience := GtLWorkbenchResilienceExamples new.
	theResilience
		write: (theResilience
				pulseOf: aWorkSession
				writtenAgo: 3 minutes
				levelsAgo: 0 seconds)
		for: aWorkSession.
	aWorkSession workbench monitor probe: aWorkSession.
	aScripter := GtLWorkbenchScripterExamples new toolOn: aWorkSession.
	aSubmenu := GtLWorkbenchScripterExamples new
			openLifecycleSubmenuOf: #stopImage
			in: aScripter.
	theGroups := OrderedDictionary new.
	(self lifecycleMenuItemsIn: aScripter)
		do: [ :each | 
			each id asSymbol
				ifNil: [ theGroups at: each text asString put: OrderedCollection new ]
				ifNotNil: [ :anId | theGroups values last add: anId ] ].
	self
		assert: theGroups keys asArray
		equals: #('Start' 'Stop' 'Processes' 'Installation' 'Removal').
	self
		assert: (theGroups at: 'Start') asArray
		equals: #(#'work-session-action-startAndContinue' #'work-session-action-startAndContinue-acp' #'work-session-action-startImage' #'work-session-action-startWithAGtWindow' #'work-session-action-retry').
	self
		assert: (theGroups at: 'Stop') asArray
		equals: #(#'work-session-action-stopAgent' #'work-session-action-shutdown' #'work-session-action-stopImage' #'work-session-action-stopWithoutSaving' #'work-session-action-killImage').
	self
		assert: (theGroups at: 'Processes') asArray
		equals: #(#'work-session-action-interruptImage' #'work-session-action-suspendRestoredProcesses').
	theSteps := aSubmenu plan steps collect: [ :each | each label ].
	self
		assert: (theSteps includes: 'Quit image (cannot save: the image does not respond)').
	self
		assert: ((aSubmenu query // #'plan-summary') anyOne text asString
				beginsWith: theSteps size printString , ' steps').
	aScripter
		mouseMoveOverStep: [ :aStep | 
			aStep
				label: 'Hover Stop without saving';
				onSpaceRoot;
				id: #'work-session-action-stopWithoutSaving' ].
	aScripter pulseUntilReady.
	aSubmenu := (aScripter space root query // GtLWorkSessionActionPlanElement) all
			detect: [ :each | each plan kindKey = #stopWithoutSaving ].
	self
		assert: (aSubmenu plan steps collect: [ :each | each label ]) asArray
		equals: #('Quit image' 'Wait until the image process ended' 'Keep the unsaved work').
	^ theGroups
]

{ #category : 'support' }
GtLWorkSessionGlanceExamples >> lifecycleMenuItemsIn: aScripter [
	"The children of the open Lifecycle menu: a group's label, then its items."

	| anItem |
	aScripter space root
		allChildrenBreadthFirstDo: [ :each | each id asSymbol = #'work-session-action-stopImage' ifTrue: [ anItem := each ] ].
	^ anItem parent children
]

{ #category : 'support' }
GtLWorkSessionGlanceExamples >> minimumDistance [
	^ 60
]

{ #category : 'examples' }
GtLWorkSessionGlanceExamples >> newSessionDropdownInspectsTheCreatePlanAndRunsIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.8 the New session dropdown has Inspect plan next to Create: it opens the Create plan (the operation with its steps, not run) in the next pane; Run there submits that very operation, which makes the work session and opens it'>
	| aWorkbench aScripter aForm aPreview aPlan aWorkSession |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aScripter := GtLWorkbenchScripterExamples new
			scripterOn: aWorkbench gtDefaultInspectorTool
			model: aWorkbench.
	aScripter
		clickStep: [ :s | 
			s
				label: 'New session';
				id: #newSession ].
	aForm := GtLWorkbenchScripterExamples new dropdownFormIn: aScripter.
	aPreview := aForm previewed.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Inspect plan';
				onSpaceRoot;
				id: #'inspect-create-plan' ].
	aScripter pulseUntilReady.
	self assert: aWorkbench workSessions size equals: 2.
	self assert: aScripter element pages size equals: 2.
	aPlan := (aScripter element pages last contentElement query // GtInspector)
			anyOne objectHolder object.
	self assert: aPlan class equals: GtLWorkSessionCreatePlan.
	self assert: aPlan operation == aPreview.
	self assert: aPlan operation isPlan.
	self assert: aPlan operation steps notEmpty.
	self
		assert: (aScripter space root query // GtLWorkSessionRequestElement) isEmpty.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Run the Create plan';
				id: #'run-create-plan' ].
	aScripter pulseUntilReady.
	self assert: aWorkbench workSessions size equals: 3.
	aWorkSession := aWorkbench workSessions last.
	self assert: aWorkSession == aPreview workSession.
	self assert: aWorkSession submissions lastOperation == aPreview.
	self assert: aPreview isDone description: [ aPreview summary ].
	self assert: aPreview requestedBy equals: 'create plan'.
	self
		assert: (aScripter element query // GtLWorkSessionToolElement) anyOne workSession
				== aWorkSession.
	^ aScripter
]

{ #category : 'examples - ids' }
GtLWorkSessionGlanceExamples >> newSessionIdsCarryTheCreationMinute [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-8.2 agent-workbench/request-9.14 a new session id is session-<yyyymmdd>-<hhmm>-<4 base-36 characters> whatever the title: ordered by creation and unique within a minute; existing ids (<slug>-<4 characters>, <slug>-<stamp>-<4 characters>) keep working, because a session is its folder'>
	| anOld aWorkbench aRequest aNew |
	anOld := GtLWorkbenchExamples new createdWorkSession.
	self assert: anOld name equals: 'session-0001'.
	aWorkbench := anOld workbench.
	aWorkbench system idGenerator: GtLIdGenerator new.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aNew := (aWorkbench create: aRequest) workSession.
	self assert: (aNew name matchesRegex: 'session-20261202-1000-[0-9a-z]{4}').
	self assert: aNew directory basename equals: aNew name.
	self assert: aNew status state equals: GtLWorkSessionState running.
	self
		assert: (aWorkbench workSessions collect: [ :each | each name ]) asArray
		equals: {'session-0001'.
				aNew name}.
	self assert: anOld status state equals: GtLWorkSessionState running.
	^ aNew
]

{ #category : 'examples - overview' }
GtLWorkSessionGlanceExamples >> overviewOfAnImageOnlySessionHasNoAgentRows [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.10 the Overview shows no empty agent rows: without activity no Now, Context size, Tokens, Tool calls or Subagents; without an agent no Conversations, Resume in a terminal or Agent folder'>
	| aWorkbench aWorkSession theLabels |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := (GtLWorkSessionRequest
			workbench: aWorkbench
			profile: (aWorkbench profileNamed: 'Image only')) preview workSession.
	self assert: aWorkSession activity isNil.
	theLabels := aWorkSession overviewRows collect: [ :each | each label ].
	self
		assert: (theLabels
				includesAny: #('Agent' 'Now' 'Context size' 'Tokens' 'Tool calls' 'Subagents' 'Conversations' 'Resume in a terminal' 'Agent folder'))
				not.
	self assert: (theLabels includes: 'Image').
	self
		assert: ((aWorkbench newRequest preview workSession overviewRows
				collect: [ :each | each label ]) includes: 'Resume in a terminal').
	^ aWorkSession overviewRows
]

{ #category : 'examples' }
GtLWorkSessionGlanceExamples >> overviewResumeRowOpensTheResumeCommandThatRuns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.10 the Overview''s Resume in a terminal row sends a resume command (line, folder, environment names, conversation); inspected, its Run continues the conversation through the workbench, traced'>
	| aWorkSession aView anItem aCommand aScripter anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	aView := aWorkSession gtOverviewFor: GtPhlowEmptyView new.
	anItem := aView itemsProviderComputation value
			detect: [ :each | each label = 'Resume in a terminal' ].
	aCommand := aView transformation transformedValueFrom: anItem selection: #(9).
	self assert: aCommand class equals: GtLResumeCommand.
	self assert: aCommand line equals: aWorkSession agent resumeLine.
	self assert: aCommand directory equals: aWorkSession agentFolder directory.
	self assert: (aCommand environmentNames includes: 'HOME').
	self assert: aCommand action key equals: #continueConversation.
	aScripter := GtLWorkbenchScripterExamples new
			scripterOn: (GtInspectorTool forObject: aCommand)
			model: aWorkSession.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Run the resume command';
				id: #'resume-command-run' ].
	aScripter pulseUntilReady.
	anOperation := aWorkSession submissions lastOperation.
	self assert: anOperation kindKey equals: #continueConversation.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation requestedBy equals: 'resume command'.
	self assert: anOperation steps notEmpty.
	self assert: aScripter element pages size equals: 2.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkSessionGlanceExamples >> overviewRowsOpenTheirObjects [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.10 every row of the Overview carries the object it opens (status, activity, agent, services, installation, folders, spec, the latest operation), never its text; Tool calls opens the tool calls, Context size the context samples, Subagents the subagents'>
	| aWorkSession aView theObjects |
	aWorkSession := GtLWorkSessionViewsExamples new workSessionWithThreeTurns.
	aView := aWorkSession gtOverviewFor: GtPhlowEmptyView new.
	theObjects := (aView itemsProviderComputation value
			collect: [ :each | each label -> (aView transformation transformedValueFrom: each selection: #(1)) ])
			asOrderedDictionary.
	self assert: (theObjects at: 'Image') class equals: GtLWorkSessionStatus.
	self
		assert: (theObjects at: 'Resume in a terminal') class
		equals: GtLResumeCommand.
	self assert: (theObjects at: 'Agent folder') equals: aWorkSession agentFolder.
	self assert: (theObjects at: 'Ports') equals: aWorkSession services.
	self assert: (theObjects at: 'Conversations') == aWorkSession agent.
	self assert: (theObjects includesKey: 'Profile') not.
	self
		assert: (theObjects at: 'Last outcome') == aWorkSession submissions lastOperation.
	self assert: (theObjects at: 'Tool calls') size equals: 6.
	self
		assert: ((theObjects at: 'Tool calls')
				allSatisfy: [ :each | each class = GtLSessionChatToolCall ]).
	self
		assert: (theObjects at: 'Context size') size
		equals: aWorkSession activity contextSamples size.
	self
		assert: ((theObjects values reject: [ :each | each isNil ])
				noneSatisfy: [ :each | each isString ]).
	^ theObjects
]

{ #category : 'examples - playground' }
GtLWorkSessionGlanceExamples >> playgroundEvaluatesInTheAgentImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.9 a work session opens a playground on its image: the code goes through the control channel to the agent image and the answer (a remote proxy or a printed value) is what the user inspects'>
	| aWorkSession aPlayground anEvaluation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession system host processes
		answer: [ :aSource | 7 ]
		toEvaluationsIncluding: '3 + 4'.
	aPlayground := aWorkSession imagePlayground.
	anEvaluation := aPlayground evaluate: '3 + 4'.
	self assert: anEvaluation result isSuccess.
	self assert: anEvaluation object equals: 7.
	self
		assert: (aWorkSession imageController controlChannel evaluations includes: '3 + 4').
	self assert: aPlayground results first == anEvaluation.
	self assert: aPlayground source equals: '3 + 4'.
	^ aPlayground
]

{ #category : 'examples - playground' }
GtLWorkSessionGlanceExamples >> playgroundEvaluatesInTheBackgroundAndShowsItPending [
	"The evaluation runs at the workbench's background priority, below the UI and below this example in a build, so the example waits for its end on its semaphore up to 30 s, and its channel waits up to 10 s for the fake image, which answers in this image: a busy image runs it later."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.9 Do it does not wait for the agent image: the evaluation runs in the background and is pending in Results until the image answers'>
	| aWorkSession anAnswer aDone aPlayground anEvaluation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession imageController controlChannel timeout: 10 seconds.
	aWorkSession system scheduler: GtLForkingScheduler new.
	anAnswer := Semaphore new.
	aDone := Semaphore new.
	aWorkSession system host processes
		answer: [ :aSource | 
			anAnswer waitTimeoutSeconds: 5.
			7 ]
		toEvaluationsIncluding: '3 + 4'.
	aPlayground := aWorkSession imagePlayground.
	anEvaluation := aPlayground evaluate: '3 + 4' thenDo: [ :each | aDone signal ].
	self assert: anEvaluation isPending.
	self assert: (anEvaluation printString endsWith: 'evaluating…').
	anAnswer signal.
	self
		assert: (aDone waitTimeoutSeconds: 30) not
		description: 'the evaluation did not end within 30 s'.
	self assert: anEvaluation object equals: 7.
	^ aPlayground
]

{ #category : 'examples - playground' }
GtLWorkSessionGlanceExamples >> playgroundKeepsAFailureAsAResult [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.9 code that fails in the agent image comes back as a failed result to inspect, never as a debugger in the workbench image; a stopped image answers a failed result too'>
	| aWorkSession aPlayground aFailure aStopped |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession system host processes
		answer: [ :aSource | 
			PharoLinkRemoteError new
				errorMessage: 'ZeroDivide';
				signal ]
		toEvaluationsIncluding: '1 / 0'.
	aPlayground := aWorkSession imagePlayground.
	aFailure := aPlayground evaluate: '1 / 0'.
	self assert: aFailure result isSuccess not.
	self assert: (aFailure result errorText includesSubstring: 'ZeroDivide').
	self assert: aFailure object == aFailure.
	self assert: aPlayground results size equals: 1.
	self assert: aWorkSession stopImage isDone.
	aStopped := aPlayground evaluate: '3 + 4'.
	self assert: aStopped result isSuccess not.
	self assert: aPlayground results size equals: 2.
	^ aPlayground
]

{ #category : 'examples - playground' }
GtLWorkSessionGlanceExamples >> playgroundOnAnUnresponsiveImageAnswersAtOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.9 the playground does not ask an image that does not respond: it answers a failed result at once, so the workbench image does not wait for the channel''s timeout'>
	| aWorkSession theResilience anEvaluation aDuration |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	theResilience := GtLWorkbenchResilienceExamples new.
	theResilience
		write: (theResilience
				pulseOf: aWorkSession
				writtenAgo: 3 minutes
				levelsAgo: 0 seconds)
		for: aWorkSession.
	aWorkSession workbench monitor probe: aWorkSession.
	self assert: aWorkSession status state equals: GtLWorkSessionState unresponsive.
	(aWorkSession system host processes processes
		detect: [ :each | each identity isSameProcessAs: aWorkSession imageController identity ])
		beHanging.
	aDuration := Time
			millisecondsToRun: [ anEvaluation := aWorkSession imagePlayground evaluate: '3 + 4' ].
	self assert: aDuration < 1000.
	self assert: anEvaluation isPending not.
	self
		assert: (anEvaluation result errorText
				beginsWith: 'the image does not respond: no pulse').
	self
		assert: (aWorkSession imageController controlChannel evaluations includes: '3 + 4') not.
	^ anEvaluation
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> readOnlyWorkbenchImageCannotChangeCategories [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.12 agent-workbench/rule-3 only the lease holder writes categories.json: a second workbench image on the same root refuses to add a category with the lease as its reason, shows above its Sessions list only that the categories cannot change while read-only (the note under the header of the Workbench tool says why, once), disables its labelled Add category button, and leaves the file as it was'>
	| aFirst aSecond aRefusal aScripter aList |
	aFirst := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	self assert: aFirst lease acquire.
	self assert: (aFirst addCategory: 'Parser') isNil.
	aSecond := GtLWorkbenchExamples new secondWorkbenchImageOn: aFirst.
	aRefusal := aSecond addCategory: 'Mine'.
	self
		assert: (aRefusal includesSubstring: 'another GT image manages these work sessions').
	self assert: aSecond categories names asArray equals: #('Parser').
	aScripter := GtLWorkbenchScripterExamples new listScripterOn: aSecond.
	aList := GtLWorkbenchScripterExamples new listElementIn: aScripter.
	self assert: (aRefusal beginsWith: 'read-only: ').
	self
		assert: aList categoriesProblemText
		equals: 'categories cannot change: read-only'.
	self
		assert: (aList query // #'category-new') anyOne label asString
		equals: 'Add category'.
	self assert: (aList query // #'category-new') anyOne isEnabled not.
	^ aScripter
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> readOnlyWorkbenchImageFoldsInMemory [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.12 agent-workbench/rule-3 a workbench image that may not write categories.json still folds: in memory, starting from the file''s folds, for all of its lists; the file and the lease holder''s folds stay as they were. When it may write again before its list is rebuilt, a click does what the list shows: it unfolds a category shown folded'>
	| aFirst aSecond aBefore aRefusal aScripter aList |
	aFirst := self workbenchWithAParserCategory.
	self assert: aFirst lease acquire.
	self assert: (aFirst toggleCategory: 'Parser') isNil.
	aSecond := GtLWorkbenchExamples new secondWorkbenchImageOn: aFirst.
	aSecond catalog scan.
	aBefore := (aFirst layout root / 'categories.json') contents.
	self assert: (aSecond isCategoryCollapsed: 'Parser').
	aScripter := GtLWorkbenchScripterExamples new listScripterOn: aSecond.
	aList := GtLWorkbenchScripterExamples new listElementIn: aScripter.
	self
		click: [ (self headerOf: 'Uncategorised' in: aList) toggleElement ]
		labelled: 'Fold Uncategorised in the second workbench image'
		in: aScripter.
	self
		assert: (aList headers collect: [ :each | each isCollapsedShown ]) asArray
		equals: #(true true).
	self assert: aList rows isEmpty.
	aRefusal := aSecond toggleCategory: 'Parser'.
	self
		assert: (aRefusal includesSubstring: 'another GT image manages these work sessions').
	self assert: (aSecond isCategoryCollapsed: 'Parser') not.
	self assert: (aFirst layout root / 'categories.json') contents equals: aBefore.
	self assert: (aFirst isCategoryCollapsed: 'Parser').
	self assert: (aFirst isCategoryCollapsed: 'Uncategorised') not.
	aScripter pulseUntilReady.
	aFirst lease release.
	self
		click: [ (self headerOf: 'Uncategorised' in: aList) nameElement ]
		labelled: 'Unfold Uncategorised, shown folded, once the second workbench image may write'
		in: aScripter.
	self
		assert: ((self categoriesFileOf: aSecond) at: 'collapsed') asArray
		equals: #('Parser').
	self
		assert: (aList headers collect: [ :each | each isCollapsedShown ]) asArray
		equals: #(true false).
	^ aScripter
]

{ #category : 'examples - overview' }
GtLWorkSessionGlanceExamples >> resumeCommandRunsThePlanItShows [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.10 agent-workbench/rule-21 the resume command''s Plan tab shows the very operation its Run submits'>
	| aWorkSession aCommand aShown anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	aCommand := GtLResumeCommand workSession: aWorkSession.
	aShown := aCommand plan.
	self assert: aCommand plan == aShown.
	anOperation := aCommand runFrom: BlElement new.
	self assert: anOperation == aShown.
	self assert: aWorkSession submissions lastOperation == aShown.
	self assert: aShown isDone description: [ aShown summary ].
	^ aCommand
]

{ #category : 'examples - playground' }
GtLWorkSessionGlanceExamples >> servicesViewOpensThePlaygroundThatEvaluatesAndSpawnsTheAnswer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.9 the Services view (and the work session''s actions) open the playground; its Do it evaluates the edited code in the agent image and opens the answer in the next pane'>
	| aWorkSession aScripter aPlayground theExamples |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession system host processes
		answer: [ :aSource | 'the agent image' ]
		toEvaluationsIncluding: 'Smalltalk imagePath'.
	theExamples := GtLWorkbenchScripterExamples new.
	aScripter := GtLWorkSessionViewsExamples new
			scripterOn: aWorkSession
			tab: 'Services'.
	theExamples click: #'services-open-playground' in: aScripter.
	self assert: aScripter element pages size equals: 2.
	aPlayground := (aScripter element pages last contentElement query
			// GtInspector) anyOne objectHolder object.
	self assert: aPlayground class equals: GtLImagePlayground.
	self assert: aPlayground workSession == aWorkSession.
	theExamples click: #'image-playground-do-it' in: aScripter.
	self assert: aScripter element pages size equals: 3.
	self
		assert: (aScripter element pages last contentElement query // GtInspector) anyOne
				objectHolder object
		equals: 'the agent image'.
	self assert: aPlayground results size equals: 1.
	self
		assert: ((aWorkSession gtActions collect: [ :each | each id ])
				includes: #'work-session-playground').
	^ aScripter
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> sessionsListIsGroupedByCategoryAndADropMovesASession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.12 the Sessions list is grouped by category (each with its count, Uncategorised last); + adds a category (a refused name says why); a session row dragged with the mouse onto a category header moves the session there; a header''s menu renames or removes its category'>
	| aWorkbench aScripter aList aParser theTexts |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aParser := aWorkbench workSessions second.
	aScripter := GtLWorkbenchScripterExamples new listScripterOn: aWorkbench.
	aList := GtLWorkbenchScripterExamples new listElementIn: aScripter.
	self
		assert: (aList headers collect: [ :each | each categoryText ]) asArray
		equals: #('Uncategorised (2)').
	self addCategory: 'Uncategorised' in: aScripter.
	self
		assert: (aScripter space root query // GtLWorkSessionCategoryEditorElement) anyOne
				problemText
		equals: 'Uncategorised is where sessions without a category are'.
	self addCategory: 'Parser' in: aScripter.
	self assert: aWorkbench categories names asArray equals: #('Parser').
	self
		drag: aParser
		onto: 'Parser'
		in: aList
		with: aScripter.
	self assert: (aWorkbench categories categoryOf: aParser) equals: 'Parser'.
	theTexts := (aList headers collect: [ :each | each categoryText ]) asArray.
	self assert: theTexts equals: #('Parser (1)' 'Uncategorised (1)').
	self
		assert: (aList rows collect: [ :each | each titleText ]) asArray
		equals: #('Review the parser' 'Fix the debugger').
	^ aScripter
]

{ #category : 'examples' }
GtLWorkSessionGlanceExamples >> sessionsListShowsTheSessionBarAndTheStatusBadge [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 each row of the Sessions list starts with a vertical bar in the session''s own colour, as tall as the row, and shows the status as a badge in its reserved colour'>
	| aWorkbench aScripter theRows |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aScripter := GtLWorkbenchScripterExamples new
			scripterOn: aWorkbench gtDefaultInspectorTool
			model: aWorkbench.
	theRows := (aScripter element query // GtLWorkSessionRowElement) all.
	self assert: theRows size equals: 2.
	theRows
		with: aWorkbench workSessions
		do: [ :aRow :aWorkSession | 
			self assert: aRow bar barColor equals: aWorkSession appearance marker.
			self assert: aRow bar width equals: 4.
			self assert: aRow bar height > (aRow height * 0.7).
			self assert: aRow bar boundsInSpace left < aRow titleLabel boundsInSpace left.
			self assert: aRow badge badgeColor equals: GtLStatusBadge working color.
			self assert: aRow badge labelText equals: 'Working'.
			self assert: aRow badge isVisibleInSpace ].
	self assert: theRows first bar barColor ~= theRows second bar barColor.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkSessionGlanceExamples >> statusBadgeFollowsTheAgentAndTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 the status badge says working, ready for input, asked you, done or stopped, derived from the hook events, the agent run and the image facts the monitor has'>
	| aWorkSession |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession statusBadge key equals: #working.
	self
		assert: (self glanceOf: aWorkSession withEvent: #turnEnded) key
		equals: #readyForInput.
	self
		assert: (self glanceOf: aWorkSession withEvent: #needsPermission) key
		equals: #asked.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession statusBadge key equals: #done.
	self assert: aWorkSession stopImage isDone.
	self assert: aWorkSession statusBadge key equals: #stopped.
	self
		assert: aWorkSession statusBadge color
		equals: GtLStatusBadge stopped color.
	^ aWorkSession statusBadge
]

{ #category : 'examples' }
GtLWorkSessionGlanceExamples >> statusBadgesHaveReservedColours [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 every status badge has a reserved colour that no session colour of the palette uses and that is far from every session colour and every other status colour'>
	| theMarkers theStatuses |
	theMarkers := GtLWorkSessionColorPalette default appearances
			collect: [ :each | each marker ].
	theStatuses := GtLStatusBadge all.
	self
		assert: (theStatuses collect: [ :each | each key ]) asSet size
		equals: theStatuses size.
	theStatuses
		do: [ :aStatus | 
			self assert: aStatus builtFrom notEmpty.
			theMarkers
				do: [ :aMarker | 
					self
						assert: (self distanceFrom: aStatus color to: aMarker) >= self minimumDistance
						description: [ aStatus label , ' is too close to a session colour' ] ].
			(theStatuses copyWithout: aStatus)
				do: [ :anOther | 
					self
						assert: (self distanceFrom: aStatus color to: anOther color) >= self minimumDistance
						description: [ aStatus label , ' is too close to ' , anOther label ] ] ].
	^ theStatuses
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> theSelectionFollowsItsSessionWhenRowsAndHeadersAreAddedAbove [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.12 the list selects by work session, not by index, also when a rebuild adds a row or a header above the selected session: after a Create moved into the category above and after Add category, the same session is selected and nothing more is open'>
	| aWorkbench aDebugger aScripter aList aTool aNew |
	aWorkbench := self workbenchWithAParserCategory.
	aDebugger := aWorkbench workSessions first.
	aScripter := GtLWorkbenchScripterExamples new listScripterOn: aWorkbench.
	aList := GtLWorkbenchScripterExamples new listElementIn: aScripter.
	self
		click: [ aList rows detect: [ :each | each workSession == aDebugger ] ]
		labelled: 'Open Fix the debugger'
		in: aScripter.
	aTool := (aScripter element query // GtLWorkSessionToolElement) anyOne.
	aNew := (aWorkbench
			create: ((GtLWorkbenchExamples new requestIn: aWorkbench)
					title: 'Parser flake';
					yourself)) workSession.
	self assert: (aWorkbench put: aNew intoCategory: 'Parser') isNil.
	aScripter pulseUntilReady.
	self
		assert: (aList rows collect: [ :each | each titleText ]) asArray
		equals: #('Review the parser' 'Parser flake' 'Fix the debugger').
	self assert: aList selectedWorkSession == aDebugger.
	self assert: (aWorkbench addCategory: 'Memory') isNil.
	aScripter pulseUntilReady.
	self assert: aList selectedWorkSession == aDebugger.
	self
		assert: (aList selectedRows collect: [ :each | each titleText ]) asArray
		equals: #('Fix the debugger').
	self assert: aScripter element pages size equals: 2.
	self
		assert: (aScripter element query // GtLWorkSessionToolElement) anyOne == aTool.
	^ aScripter
]

{ #category : 'examples - status badge' }
GtLWorkSessionGlanceExamples >> unknownAgentLivenessIsNotNotResponding [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 one name per condition: the state of an image that does not respond is labelled Not responding, like its badge; an agent whose liveness the monitor cannot tell gets its own grey Agent unknown badge, not Not responding'>
	| aWorkSession aBadge |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aBadge := self
			glanceOf: aWorkSession
			inState: #running
			imageAlive: true
			changing: [ :theFacts | theFacts agentLiveness: GtLAgentLiveness unknown ].
	self assert: aBadge key equals: #agentUnknown.
	self assert: aBadge label equals: 'Agent unknown'.
	self assert: aBadge color ~= GtLStatusBadge notResponding color.
	self
		assert: GtLWorkSessionState unresponsive label
		equals: GtLStatusBadge notResponding label.
	^ aBadge
]

{ #category : 'examples - categories' }
GtLWorkSessionGlanceExamples >> workbenchWithAParserCategory [
	<gtExample>
	| aWorkbench |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	self assert: (aWorkbench addCategory: 'Parser') isNil.
	self
		assert: (aWorkbench put: aWorkbench workSessions second intoCategory: 'Parser') isNil.
	^ aWorkbench
]
