"
I style the texts an agent wrote as Markdown, the way the gt4llm chats style their messages ({{gtClass:GtLMessageStyler}}).

The Chat ({{gtClass:GtLFullChatElement}}, {{gtClass:GtLAgentTurnElement}}), the Last answer view ({{gtMethod:GtLAgentAnswer>>#styledText}}) and the Texts view of a turn use {{gtMethod:GtLAnswerStyler class>>#styledTextOf:}}, so an answer looks the same everywhere. The model keeps the plain texts; only what is shown is styled.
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
