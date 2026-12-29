"
I am the MCP servers section of the New session form: which MCP servers the agent of the work session gets, and how it gets them.

I list the servers the request can give the agent ({{gtMethod:GtLWorkSessionRequest>>#availableMcpServers}}) in three groups: those of the agent image, with their port (empty: one is taken from the workbench's range); those known to the workbench; and the others, added in this form. Each row has a checkbox for whether the agent gets it, its kind, where it runs, an inspect button, and a remove button for a server added here or an extra server of the image. Add MCP server adds another server of the image, or opens a small editor for a server of a registered kind ({{gtClass:GtLMcpServerConfiguration}}) that shows its problems and refuses a name already used. Under the servers I say how the agent gets them for its run mode ({{gtClass:GtLMcpDelivery}}), a choice when the agent kind offers more than one way.

Every change edits the request, then the form refreshes its fields, me among them ({{gtMethod:GtLRequestFieldElement>>#refreshForm}}).
"
Class {
	#name : 'GtLMcpServersFieldElement',
	#superclass : 'GtLRequestFieldElement',
	#instVars : [
		'draft'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'private' }
GtLMcpServersFieldElement >> addDeliveryOf: anAgentKind [
	"The ways of the kind for the run mode: a choice when there are several, else its one line; then what the run mode adds for that kind."

	| aRunMode theChoices |
	aRunMode := request spec runMode.
	theChoices := anAgentKind
			offeredMcpDeliveryChoicesFor: aRunMode
			in: request workbench.
	theChoices ifEmpty: [ ^ self ].
	self
		addChild: (self newGroupCaption: 'How ' , anAgentKind label , ' gets them').
	theChoices size > 1
		ifTrue: [ self addChild: (self newDeliveryChoicesFrom: theChoices of: anAgentKind) ]
		ifFalse: [ self
				addChild: ((self newGreyLabel: theChoices first value)
						id: #'mcp-delivery-line';
						yourself) ].
	(anAgentKind mcpDeliveryNoteIn: aRunMode)
		ifNotNil: [ :aNote | 
			self
				addChild: ((self newGreyLabel: aNote)
						id: #'mcp-delivery-note';
						yourself) ]
]

{ #category : 'editing' }
GtLMcpServersFieldElement >> addDraft [
	(draft problemsFor: request) ifNotEmpty: [ ^ self updateDraftProblems ].
	(request reasonNotToAddMcpServer: draft)
		ifNotNil: [ :aReason | ^ (self query // #'mcp-editor-problems') anyOne text: aReason ].
	request addMcpServerConfiguration: draft.
	draft := nil.
	self refreshForm
]

{ #category : 'private' }
GtLMcpServersFieldElement >> addGroup: aCaption with: theServers [
	theServers ifEmpty: [ ^ self ].
	self addChild: (self newGroupCaption: aCaption).
	theServers do: [ :each | self addChild: (self newRowFor: each) ]
]

{ #category : 'accessing' }
GtLMcpServersFieldElement >> draft [
	^ draft
]

{ #category : 'editing' }
GtLMcpServersFieldElement >> editNew: aChoice [
	draft := (GtLFormChoices classUnder: GtLMcpServerConfiguration at: aChoice) new
]

{ #category : 'private' }
GtLMcpServersFieldElement >> idFor: aPrefix of: aServer [
	^ (aPrefix , '-' , aServer key) asSymbol
]

{ #category : 'initialization' }
GtLMcpServersFieldElement >> initialize [
	super initialize.
	self id: #'mcp-servers'
]

{ #category : 'private' }
GtLMcpServersFieldElement >> isRemovable: aServer [
	"Servers added in this form, and image servers besides the main one."

	^ (request isAddedMcpServer: aServer)
		or: [ aServer isServedByTheAgentImage and: [ aServer key ~= 'mcp' ] ]
]

{ #category : 'private' }
GtLMcpServersFieldElement >> newAddButton [
	^ BrButton new
		aptitude: BrGlamorousButtonWithIconAndLabelAptitude new
				+ (BrGlamorousWithExplicitDropdownAptitude
						handle: [ BrButton new
								aptitude: BrGlamorousButtonWithIconAndLabelAptitude new
										- BrGlamorousButtonExteriorAptitude;
								icon: BrGlamorousVectorIcons add;
								label: 'Add MCP server' ]
						content: [ self newAddMenu ]);
		icon: BrGlamorousVectorIcons add;
		label: 'Add MCP server';
		id: #'mcp-add';
		margin: (BlInsets top: 4)
]

{ #category : 'private' }
GtLMcpServersFieldElement >> newAddItem: aKey label: aString action: aBlock [
	^ BrButton new
		aptitude: BrGlamorousButtonWithLabelAptitude new - BrGlamorousButtonExteriorAptitude;
		label: aString;
		id: ('mcp-add-' , aKey) asSymbol;
		action: [ :aButton | 
			aButton fireEvent: BrDropdownHideWish new.
			aBlock value.
			self refreshForm ]
]

{ #category : 'private' }
GtLMcpServersFieldElement >> newAddMenu [
	| theItems |
	theItems := OrderedCollection new.
	theItems
		add: (self
				newAddItem: #image
				label: 'Another MCP server of the image'
				action: [ request addMcpService ]).
	(request workbench formChoicesUnder: GtLMcpServerConfiguration)
		do: [ :aChoice | 
			theItems
				add: (self
						newAddItem: aChoice key
						label: aChoice value
						action: [ self editNew: aChoice key ]) ].
	^ BrVerticalPane new
		fitContent;
		padding: (BlInsets all: 4);
		addChildren: theItems
]

{ #category : 'private' }
GtLMcpServersFieldElement >> newCheckboxFor: aServer [
	^ BrCheckbox new
		aptitude: BrGlamorousCheckboxAptitude;
		id: (self idFor: 'mcp-enable' of: aServer);
		checked: (aServer isEnabledIn: request draftSpec);
		whenCheckedDo: [ request enableMcpServer: aServer key.
			self refreshForm ];
		whenUncheckedDo: [ request disableMcpServer: aServer key.
			self refreshForm ]
]

{ #category : 'initialization' }
GtLMcpServersFieldElement >> newDeliveryChoicesFrom: theChoices of: anAgentKind [
	"One toggle per delivery the run mode tells apart, the kind's active."

	| aRunMode aGroup |
	aRunMode := request spec runMode.
	aGroup := GtLFormChoices
			toggleGroupOf: theChoices
			id: #'mcp-delivery'
			onSelect: [ :aKey | 
				aKey = (anAgentKind mcpDeliveryChoiceIn: aRunMode)
					ifFalse: [ request useMcpDeliveryChoice: aKey.
						self refreshForm ] ].
	GtLFormChoices
		select: (anAgentKind mcpDeliveryChoiceIn: aRunMode)
		in: aGroup.
	^ aGroup
]

{ #category : 'private' }
GtLMcpServersFieldElement >> newEditorPane [
	| aProblemsLabel theProblems anAddButton |
	theProblems := draft problemsFor: request.
	aProblemsLabel := BrLabel new
			aptitude: (BrGlamorousLabelAptitude new
					fontSize: 11;
					foreground: Color red);
			id: #'mcp-editor-problems';
			text: ('; ' join: theProblems).
	anAddButton := BrButton new
			aptitude: BrGlamorousButtonWithLabelAptitude new;
			label: 'Add';
			id: #'mcp-editor-add';
			action: [ self addDraft ].
	^ BrVerticalPane new
		id: #'mcp-editor';
		hMatchParent;
		vFitContent;
		cellSpacing: 4;
		padding: (BlInsets all: 6);
		border: (BlBorder paint: Color veryLightGray width: 1);
		addChildren: {self newGroupCaption: 'New ' , draft kindLabel , ' MCP server'}
				, (draft formFields collect: [ :each | self newFieldEditorFor: each ])
				, {aProblemsLabel.
						BrHorizontalPane new
							fitContent;
							cellSpacing: 6;
							addChildren: {anAddButton.
									BrButton new
										aptitude: BrGlamorousButtonWithLabelAptitude new;
										label: 'Cancel';
										id: #'mcp-editor-cancel';
										action: [ draft := nil.
											self refreshForm ]}}
]

{ #category : 'private' }
GtLMcpServersFieldElement >> newFieldEditorFor: aField [
	| anEditor |
	anEditor := BrEditor new
			aptitude: BrGlamorousRegularEditorAptitude new;
			border: (BlBorder paint: Color lightGray width: 1);
			padding: (BlInsets all: 4);
			hMatchParent;
			vFitContent;
			id: ('mcp-editor-' , aField key) asSymbol;
			text: (draft perform: aField key).
	anEditor editor
		when: BrTextEditorModifiedEvent
		do: [ :anEvent | 
			draft perform: aField key asMutator with: anEditor text asString.
			self updateDraftProblems ].
	^ BrVerticalPane new
		hMatchParent;
		vFitContent;
		addChildren: {self newGroupCaption: aField value.
				anEditor}
]

{ #category : 'private' }
GtLMcpServersFieldElement >> newGreyLabel: aString [
	^ BrLabel new
		aptitude: (GtLTextStyles greyLabelAptitudeOfSize: 11);
		text: aString
]

{ #category : 'initialization' }
GtLMcpServersFieldElement >> newGroupCaption: aString [
	^ BrLabel new
		aptitude: (GtLTextStyles greyLabelAptitudeOfSize: 12);
		margin: (BlInsets top: 4);
		text: aString
]

{ #category : 'private' }
GtLMcpServersFieldElement >> newInspectButtonFor: aServer [
	^ BrButton new
		aptitude: BrGlamorousButtonWithIconAptitude new;
		icon: BrGlamorousVectorIcons inspect;
		label: 'Inspect the configuration of ' , aServer name;
		id: (self idFor: 'mcp-inspect' of: aServer);
		action: [ :aButton | aButton phlow spawnObject: aServer ]
]

{ #category : 'private' }
GtLMcpServersFieldElement >> newPortEditorFor: aServer [
	| anEditor |
	anEditor := BrEditor new
			aptitude: BrGlamorousRegularEditorAptitude new;
			border: (BlBorder paint: Color lightGray width: 1);
			padding: (BlInsets all: 2);
			hExact: 50;
			vFitContent;
			id: (self idFor: 'mcp-port' of: aServer);
			text: ((request explicitPortForService: aServer key)
					ifNil: [ '' ]
					ifNotNil: [ :aPort | aPort printString ]).
	anEditor editor
		when: BrTextEditorModifiedEvent
		do: [ :anEvent | self port: anEditor text asString trimBoth of: aServer ].
	^ BrHorizontalPane new
		fitContent;
		alignCenterLeft;
		cellSpacing: 4;
		addChildren: {self newGreyLabel: 'port'.
				anEditor.
				(self
					newGreyLabel: '(empty: from '
							, (request workbench settings portRangeTextOfKind: #mcp) , ')')
					id: (self idFor: 'mcp-port-range' of: aServer);
					yourself}
]

{ #category : 'private' }
GtLMcpServersFieldElement >> newRemoveButtonFor: aServer [
	^ BrButton new
		aptitude: BrGlamorousButtonWithIconAptitude new;
		icon: BrGlamorousVectorIcons remove;
		label: 'Remove ' , aServer name;
		id: (self idFor: 'mcp-remove' of: aServer);
		action: [ aServer isServedByTheAgentImage
				ifTrue: [ request removeServiceNamed: aServer key ]
				ifFalse: [ request removeMcpServerNamed: aServer key ].
			self refreshForm ]
]

{ #category : 'private' }
GtLMcpServersFieldElement >> newRowFor: aServer [
	"Short lines, so that a row fits the form's narrow column: the checkbox, the name, the kind and the buttons; what the checkbox means; for an image server its port and the range it is taken from when empty, for any other server where it runs."

	| aFirstLine aSecondLine aRow |
	aFirstLine := BrHorizontalPane new
			hMatchParent;
			vFitContent;
			alignCenterLeft;
			cellSpacing: 6;
			addChildren: {self newCheckboxFor: aServer.
					BrLabel new
						aptitude: (BrGlamorousLabelAptitude new
								bold;
								fontSize: 12);
						text: aServer name.
					self newGreyLabel: aServer kindLabel.
					BlElement new
						constraintsDo: [ :c | 
							c horizontal matchParent.
							c vertical exact: 1 ].
					self newInspectButtonFor: aServer}.
	(self isRemovable: aServer)
		ifTrue: [ aFirstLine addChild: (self newRemoveButtonFor: aServer) ].
	aSecondLine := BrHorizontalPane new
			hMatchParent;
			vFitContent;
			alignCenterLeft;
			cellSpacing: 6;
			padding: (BlInsets left: 22);
			addChild: (self
					newGreyLabel: (aServer isServedByTheAgentImage
							ifTrue: [ 'offered to the agent' ]
							ifFalse: [ 'the agent gets it' ])).
	aRow := BrVerticalPane new
			id: (self idFor: 'mcp-server' of: aServer);
			hMatchParent;
			vFitContent;
			margin: (BlInsets bottom: 4);
			addChildren: {aFirstLine.
					aSecondLine}.
	aServer isServedByTheAgentImage
		ifTrue: [ aRow
				addChild: ((self newPortEditorFor: aServer)
						padding: (BlInsets left: 22)) ]
		ifFalse: [ aRow
				addChild: ((self newGreyLabel: aServer whereText)
						hMatchParent;
						padding: (BlInsets left: 22)) ].
	^ aRow
]

{ #category : 'private' }
GtLMcpServersFieldElement >> port: aString of: aServer [
	aString asInteger
		ifNil: [ request allocatePortForService: aServer key ]
		ifNotNil: [ :aPort | request port: aPort forService: aServer key ].
	self validateForm
]

{ #category : 'updating' }
GtLMcpServersFieldElement >> refreshFields [
	"The servers in three groups, the Add button, and how the agent gets them, as its kind says for the run mode."

	| theServers theKnownKeys |
	theServers := request availableMcpServers.
	theKnownKeys := request workbench knownMcpServers collect: [ :each | each key ].
	self removeChildren.
	self
		addGroup: 'Of the agent image'
		with: (theServers select: [ :each | each isServedByTheAgentImage ]).
	self
		addGroup: 'Known to the workbench'
		with: (theServers select: [ :each | theKnownKeys includes: each key ]).
	self
		addGroup: 'Other servers'
		with: (theServers
				reject: [ :each | each isServedByTheAgentImage or: [ theKnownKeys includes: each key ] ]).
	self addChild: self newAddButton.
	draft ifNotNil: [ self addChild: self newEditorPane ].
	request agentKind ifNotNil: [ :aKind | self addDeliveryOf: aKind ]
]

{ #category : 'accessing' }
GtLMcpServersFieldElement >> summaryIn: aRequest [
	"The servers the agents get: those of the image by name, the others with their kind; then how the agent gets them, unless the default way."

	| aText |
	aText := aRequest mcpServers
			ifEmpty: [ 'no MCP server' ]
			ifNotEmpty: [ :theServers | 
				', '
					join: (theServers
							collect: [ :each | each isServedByTheAgentImage ifTrue: [ each name ] ifFalse: [ each summaryText ] ]) ].
	aRequest mcpDelivery
		ifNotNil: [ :aDelivery | 
			aDelivery isDefault
				ifFalse: [ aText := aText , ' · ' , aRequest mcpDeliveryLabel ] ].
	^ aText
]

{ #category : 'editing' }
GtLMcpServersFieldElement >> updateDraftProblems [
	(self query // #'mcp-editor-problems') anyOne
		text: ('; ' join: (draft problemsFor: request))
]
