"
I am the Conversation block of the New session form: whether the work session starts a new conversation or continues one the agent keeps.

My line says what the request does (New conversation, Choose the conversation to continue, `Continues <title>`). Continue a conversation… opens a Spotter on the conversations the request's agent can continue ({{gtClass:GtLAgentConversationStore}}), read again each time it opens; a grey line under it names the store it searches. Choosing a conversation that a work session already has does not continue it in a new one: it opens that work session. Clear goes back to a new conversation, and Keep the other transcripts shows only where the chosen conversation offers it. I refresh after every change of the request, also a typed one, since the store follows the Claude folder.
"
Class {
	#name : 'GtLConversationFieldElement',
	#superclass : 'GtLRequestFieldElement',
	#instVars : [
		'caption',
		'line',
		'searchNote',
		'searchButton',
		'clearButton',
		'keepTranscriptsRow',
		'keepTranscriptsCheckbox'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'editing' }
GtLConversationFieldElement >> chooseConversationFrom: aConversation [
	"A conversation a work session has is not taken: its row names that session."

	(aConversation ownerIn: request workbench) ifNotNil: [ ^ self ].
	request continueConversation: aConversation.
	self refreshForm
]

{ #category : 'editing' }
GtLConversationFieldElement >> chooseConversationFrom: aConversation in: anElement [
	"A conversation a work session has is not taken: the Spotter opens that work session instead. A read problem the Spotter lists chooses nothing."

	aConversation isString ifTrue: [ ^ self ].
	(aConversation ownerIn: request workbench)
		ifNotNil: [ :aWorkSession | ^ anElement phlow spawnObject: aWorkSession ].
	self chooseConversationFrom: aConversation
]

{ #category : 'editing' }
GtLConversationFieldElement >> clearConversation [
	"Back to a new conversation."

	request startANewConversation.
	self refreshForm
]

{ #category : 'accessing' }
GtLConversationFieldElement >> conversationLine [
	request isContinuingAConversation ifFalse: [ ^ 'New conversation' ].
	^ request conversationToContinue
		ifNil: [ 'Choose the conversation to continue: search it, or paste its id' ]
		ifNotNil: [ :aConversation | 'Continues ' , aConversation formText ]
]

{ #category : 'accessing' }
GtLConversationFieldElement >> conversationText [
	^ line text asString
]

{ #category : 'initialization' }
GtLConversationFieldElement >> initialize [
	"My line has a row of its own above its buttons, so a narrow form does not squeeze it to a letter per line."

	super initialize.
	self
		id: #conversationBlock;
		padding: (BlInsets
				top: 0
				left: 8
				bottom: 6
				right: 8);
		border: (BlBorder paint: Color veryLightGray width: 1).
	caption := self newCaption: 'Conversation'.
	line := (self newWrappedText: '')
			id: #conversationText;
			yourself.
	searchButton := self newSearchButton.
	clearButton := self
			newButton: 'Clear'
			id: #clearConversation
			action: [ self clearConversation ].
	searchNote := (self newWrappedText: '')
			id: #conversationSearchFolder;
			visibility: BlVisibility gone;
			yourself.
	keepTranscriptsCheckbox := BrCheckbox new
			aptitude: BrGlamorousCheckboxAptitude;
			id: #keepOtherTranscripts;
			whenCheckedDo: [ self keepTranscriptsChanged: true ];
			whenUncheckedDo: [ self keepTranscriptsChanged: false ].
	keepTranscriptsRow := self
			newRowWith: {keepTranscriptsCheckbox.
					BrLabel new
						aptitude: GtLTextStyles hintCaptionAptitude;
						text: 'Keep the other transcripts (the ACP tab may then replay an older one)'}.
	self
		addChildren: {caption.
				line.
				self
					newRowWith: {searchButton.
							clearButton}.
				searchNote.
				keepTranscriptsRow}
]

{ #category : 'testing' }
GtLConversationFieldElement >> isClearConversationShown [
	^ self isShown: clearButton
]

{ #category : 'editing' }
GtLConversationFieldElement >> keepTranscriptsChanged: aBoolean [
	suppressed ifTrue: [ ^ self ].
	request keepsOriginalTranscript: aBoolean.
	self validateForm
]

{ #category : 'initialization' }
GtLConversationFieldElement >> newSearchButton [
	"The Spotter over the conversations the request's agent can continue (GtLAgentConversationStore>>#gtSearchByTitleFor: and the other searches there), read again when it opens, the latest first. Acting on one continues it. Its tooltip names the store it searches, which changes with the request."

	^ (GtSpotterDropdownButtonStencil new
		valuable: [ request continuableConversations
				ifNotNil: [ :theConversations | 
					theConversations refresh.
					theConversations ] ];
		icon: BrGlamorousVectorIcons search;
		label: 'Continue in a new work session…';
		id: #continueConversationSearch;
		extent: [ 720 @ 420 ];
		objectActOn: [ :anActOnEvent :aConversation :aButton | 
			self chooseConversationFrom: aConversation in: aButton.
			anActOnEvent beActed ];
		create)
		addAptitude: (BrGlamorousWithExplicitTooltipAptitude
				content: [ (self newWrappedText: self searchTooltip)
						hExact: 420;
						padding: (BlInsets all: 6) ]);
		yourself
]

{ #category : 'actions' }
GtLConversationFieldElement >> openConversationSearch [
	"Before I am in a space, as when a dropdown opens on the form, the Spotter waits until I am."

	| anOpen |
	anOpen := [ searchButton dispatchEvent: BrDropdownShowWish new ].
	searchButton isAttachedToSceneGraph
		ifTrue: [ anOpen value ]
		ifFalse: [ searchButton enqueueTask: (BlTaskAction new action: anOpen) ]
]

{ #category : 'updating' }
GtLConversationFieldElement >> refreshFields [
	"Everything that follows the request's conversation: whether I show, my line, Clear while the request continues one, the store the search reads, which follows the Claude folder, and Keep the other transcripts where the conversation offers it. The form refreshes me also after a typed edit."

	| theConversations aCaption |
	keepTranscriptsCheckbox checked: request keepsOriginalTranscript.
	theConversations := request continuableConversations.
	self
		visibility: (self
				visibleIf: (theConversations notNil or: [ request isContinuingAConversation ])).
	searchButton visibility: (self visibleIf: theConversations notNil).
	aCaption := theConversations ifNotNil: [ theConversations searchCaption ].
	self note: searchNote text: (aCaption ifNil: [ '' ]).
	clearButton visibility: (self visibleIf: request isContinuingAConversation).
	keepTranscriptsRow
		visibility: (self
				visibleIf: (request conversationToContinue
						ifNil: [ false ]
						ifNotNil: [ :aConversation | aConversation offersToKeepOtherTranscriptsIn: request ])).
	line text: self conversationLine
]

{ #category : 'accessing' }
GtLConversationFieldElement >> searchTooltip [
	^ request continuableConversations
		ifNil: [ '' ]
		ifNotNil: [ :theConversations | theConversations searchTooltip ]
]

{ #category : 'accessing' }
GtLConversationFieldElement >> summaryIn: aRequest [
	^ self conversationLine
]
