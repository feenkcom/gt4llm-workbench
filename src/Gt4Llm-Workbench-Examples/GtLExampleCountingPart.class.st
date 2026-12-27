"
I am a configuration part for examples that counts how often a render writes me.

I am a {{gtClass:GtLAgentConfigurationPart}} that writes `.claude/renders.md` with my count ({{gtMethod:GtLExampleCountingPart>>#renders}}), so each render of the agent configuration differs from the one before, and an example sees how often a check or a start rendered. Used by {{gtMethod:GtLWorkbenchRenderedConfigurationExamples>>#theRenderCheckWritesNothingAndAStartRendersOnce}} and {{gtMethod:GtLWorkbenchRenderedConfigurationExamples>>#aCheckNowWhileAStartRunsLeavesTheRenderOfItsStep}}.
"
Class {
	#name : 'GtLExampleCountingPart',
	#superclass : 'GtLAgentConfigurationPart',
	#instVars : [
		'renders'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'persistence' }
GtLExampleCountingPart class >> jsonType [
	^ 'example.counting'
]

{ #category : 'accessing' }
GtLExampleCountingPart >> label [
	^ 'Render counter'
]

{ #category : 'accessing' }
GtLExampleCountingPart >> renders [
	^ renders ifNil: [ 0 ]
]

{ #category : 'writing' }
GtLExampleCountingPart >> writeTo: anAgentFolder for: anAgentKind [
	renders := self renders + 1.
	^ anAgentFolder
		writeOwnedFile: '.claude/renders.md'
		contents: 'render ' , renders printString
]
