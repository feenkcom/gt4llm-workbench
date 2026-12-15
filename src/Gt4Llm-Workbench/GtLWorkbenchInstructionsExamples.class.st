"
I am the examples of where the instructions of a new agent folder come from: a Lepiter page found by its title, or the text of the request, followed by the pages the text links to, named by title for the agent to read in the image.
"
Class {
	#name : 'GtLWorkbenchInstructionsExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchInstructionsExamples >> createdPageGivesTheAgentFolderItsInstructions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.14 a request creates the missing instructions page from its text, one snippet per paragraph; from then on Create writes the page''s text, edits included, and the spec records the page and the text'>
	| aWorkbench aRequest aPage aWorkSession aPart |
	aWorkbench := self workbenchWithARulesPage.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aPage := aRequest createInstructionsPage.
	self assert: aPage exists.
	self
		assert: (aPage page children collect: [ :each | each string ]) asArray
		equals: (GtLInstructionsPage new paragraphsOf: GtLWorkbenchProfile defaultInstructions)
				asArray.
	self assert: aPage page children size equals: 3.
	aPage page addSnippet: (LeTextSnippet string: 'Commit only when asked.').
	aWorkSession := (aWorkbench create: aRequest) workSession.
	aPart := aWorkSession spec configurationParts
			detect: [ :each | each isInstructions ].
	self assert: aPart pageTitle equals: aPage title.
	self assert: (aPart text endsWith: 'Commit only when asked.').
	self
		assert: (aWorkSession agentFolder directory / 'CLAUDE.md') contents
		equals: aPart fileText.
	self
		assert: (((aWorkSession spec asDictionary at: 'agent') at: 'configurationParts') first
				at: 'page')
		equals: aPage title.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchInstructionsExamples >> instructionsGivenAsTextHaveNoPage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.14 the launch tool''s instructions argument is the text of the instructions, without the profile''s page'>
	| aRequest aPart |
	aRequest := GtLWorkbenchExamples new requestIn: self workbenchWithARulesPage.
	aRequest useInstructionsText: 'Only run the examples.'.
	self assert: aRequest instructionsPageTitle isNil.
	self assert: aRequest instructionsPage isNil.
	aPart := aRequest spec configurationParts detect: [ :each | each isInstructions ].
	self assert: aPart fileText equals: 'Only run the examples.'.
	^ aPart

]

{ #category : 'examples' }
GtLWorkbenchInstructionsExamples >> pageEditsReachTheAgentFolderAtRefresh [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.14 Refresh configuration reads the instructions page again: an edit of the page after Create makes the instructions file stale'>
	| aWorkSession aPage aRefresh |
	aWorkSession := self createdPageGivesTheAgentFolderItsInstructions.
	aPage := aWorkSession workbench lepiterDatabase
			pageNamed: GtLWorkbenchProfile defaultInstructionsPageTitle
			ifAbsent: [ nil ].
	aRefresh := GtLAgentFolderRefresh workSession: aWorkSession.
	self
		assert: (aRefresh files detect: [ :each | each path = 'CLAUDE.md' ]) state
		equals: #current.
	aPage addSnippet: (LeTextSnippet string: 'Explain each change.').
	aRefresh := GtLAgentFolderRefresh workSession: aWorkSession.
	self
		assert: (aRefresh files detect: [ :each | each path = 'CLAUDE.md' ]) state
		equals: #stale.
	self
		assert: ((aRefresh desiredContents at: 'CLAUDE.md') includesSubstring: 'Explain each change.').
	^ aRefresh

]

{ #category : 'examples' }
GtLWorkbenchInstructionsExamples >> withoutItsPageTheInstructionsAreTheTextAndItsLinkedPages [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.14 the instructions name a Lepiter page; while the database has no page of that title, the agent folder gets the request''s text, followed by the pages it links to as [[Page title]], by title, to read with getLepiterPageContents'>
	| aRequest aPart |
	aRequest := GtLWorkbenchExamples new requestIn: self workbenchWithARulesPage.
	self
		assert: aRequest instructionsPageTitle
		equals: GtLWorkbenchProfile defaultInstructionsPageTitle.
	self assert: aRequest instructionsPage exists not.
	aPart := aRequest spec configurationParts detect: [ :each | each isInstructions ].
	self assert: aPart text equals: GtLWorkbenchProfile defaultInstructions.
	self
		assert: aPart linkedPageTitles
		equals: #('Rules for Moldable Development for Glamorous Toolkit' 'Rules for styling replies').
	self
		assert: (aPart fileText endsWith: '`getLepiterPageContents` tool of the image''s MCP server:

- Rules for Moldable Development for Glamorous Toolkit
- Rules for styling replies
' withUnixLineEndings).
	^ aPart

]

{ #category : 'examples' }
GtLWorkbenchInstructionsExamples >> workbenchWithARulesPage [
	"A memory workbench whose Lepiter database has one of the pages the default instructions link to."

	<gtExample>
	| aWorkbench aPage |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aPage := LePage named: 'Rules for styling replies'.
	aPage addSnippet: (LeTextSnippet string: 'Link the classes you name.').
	aWorkbench lepiterDatabase addPage: aPage.
	self
		assert: (aWorkbench lepiterDatabase pageNamed: 'Rules for styling replies' ifAbsent: [ nil ])
		equals: aPage.
	^ aWorkbench

]
