"
I am the title and the first prompt of the New session form, under the agent and the conversation.
"
Class {
	#name : 'GtLTitleAndPromptFieldElement',
	#superclass : 'GtLRequestFieldElement',
	#instVars : [
		'titleEditor',
		'promptEditor'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'initialization' }
GtLTitleAndPromptFieldElement >> initialize [
	super initialize.
	titleEditor := self
			newEditor: #title
			onChange: [ :aString | request title: aString ].
	promptEditor := (self
			newEditor: #prompt
			onChange: [ :aString | request prompt: aString ])
			vFitContentLimited;
			constraintsDo: [ :c | 
				c minHeight: 64.
				c maxHeight: 220 ].
	self
		addChildren: {self newCaption: 'Title'.
				titleEditor.
				self
					newCaption: 'First prompt'
					hint: 'empty: the agent starts without a prompt'.
				promptEditor}
]

{ #category : 'updating' }
GtLTitleAndPromptFieldElement >> refreshFields [
	titleEditor text: (request title ifNil: [ '' ]).
	promptEditor text: (request prompt ifNil: [ '' ])
]

{ #category : 'accessing' }
GtLTitleAndPromptFieldElement >> summaryIn: aRequest [
	^ aRequest title ifNil: [ '' ]
]
