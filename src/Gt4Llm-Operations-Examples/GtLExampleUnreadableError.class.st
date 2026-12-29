"
I am an error whose messageText fails, as the text of a foreign error can; my description still answers. For the example that an operation still ends once with its cause ({{gtMethod:GtLOperationCancelExamples>>#anErrorThatEscapesItsRunEndsTheOperationOnceWithItsCause}}).
"
Class {
	#name : 'GtLExampleUnreadableError',
	#superclass : 'Error',
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLExampleUnreadableError >> description [
	^ 'an error whose text cannot be read'
]

{ #category : 'accessing' }
GtLExampleUnreadableError >> messageText [
	^ self error: 'its text cannot be read'
]
