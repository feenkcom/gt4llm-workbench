"
I test where the instructions of an agent folder come from: a Lepiter page found by its title, or the text of the request ({{gtClass:GtLInstructionsPart}}, {{gtClass:GtLInstructionsPage}}).

My examples cover:
- a request whose page is missing: the agent folder gets the request's text, followed by the pages the text links to, by title, to read with getLepiterPageContents ({{gtMethod:GtLWorkbenchInstructionsExamples>>#withoutItsPageTheInstructionsAreTheTextAndItsLinkedPages}});
- the missing page created from the text, one snippet per paragraph; from then on Create writes the page's text, edits included ({{gtMethod:GtLWorkbenchInstructionsExamples>>#createdPageGivesTheAgentFolderItsInstructions}});
- an edit of the page that reaches the agent folder at Refresh configuration ({{gtMethod:GtLWorkbenchInstructionsExamples>>#pageEditsReachTheAgentFolderAtRefresh}});
- instructions given as a text, as the launch tool gives them, which have no page ({{gtMethod:GtLWorkbenchInstructionsExamples>>#instructionsGivenAsTextHaveNoPage}}).

They use a memory workbench whose Lepiter database is in memory ({{gtMethod:GtLWorkbenchInstructionsExamples>>#workbenchWithARulesPage}}); Refresh runs against an agent image in process.

{{gtExample:GtLWorkbenchInstructionsExamples>>#withoutItsPageTheInstructionsAreTheTextAndItsLinkedPages|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLWorkbenchInstructionsExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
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
	<gtLRequirement: 'agent-workbench/request-4.14 Refresh configuration reads the instructions page again: an edit of the page after Create is in what it renders, and the agent image writes it'>
	| aWorkSession aPage anInstructions anAction aPlan |
	aWorkSession := GtLWorkbenchAgentImageConfigurationExamples new
			answeringRefreshes: self createdPageGivesTheAgentFolderItsInstructions.
	aPage := aWorkSession workbench lepiterDatabase
			pageNamed: GtLWorkbenchProfile defaultInstructionsPageTitle
			ifAbsent: [ nil ].
	anInstructions := [ ((GtLAgentConfigurationRenderer workSession: aWorkSession)
			render records
			detect: [ :each | (each at: 'kind') = 'file' and: [ (each at: 'path') = 'CLAUDE.md' ] ])
			at: 'contents' ].
	self
		assert: anInstructions value
		equals: (aWorkSession agentFolder directory / 'CLAUDE.md') contents.
	aPage addSnippet: (LeTextSnippet string: 'Explain each change.').
	self assert: (anInstructions value includesSubstring: 'Explain each change.').
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self
		assert: ((aWorkSession agentFolder directory / 'CLAUDE.md') contents
				includesSubstring: 'Explain each change.').
	^ aPlan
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
