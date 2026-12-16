"
I style the texts of a conversation as Markdown, as Gt4Llm and the ACP chat style their messages (GtLMessageStyler): the Chat, the Last answer view and the Texts view of a turn. The model keeps the plain texts.
"
Class {
	#name : 'GtLAnswerStyler',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'styling' }
GtLAnswerStyler class >> styledTextOf: aString [
	"Markdown styled as Gt4Llm's and the ACP chat style their messages."

	^ GtLMessageStyler new privateStyle: aString asRopedText
]
