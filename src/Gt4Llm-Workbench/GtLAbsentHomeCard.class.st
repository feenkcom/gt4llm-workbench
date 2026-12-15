"
I stand for a card of GT's Start section that is not shown: GtHomeMultiCardSection>>#cards drops a card that isEmpty. GT's GtEmptyHomeCard is deprecated because its create answered the card itself, so showing it anywhere looped; I answer an empty frame, as GtHomeEmptySection does for a section.
"
Class {
	#name : 'GtLAbsentHomeCard',
	#superclass : 'GtHomeCard',
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLAbsentHomeCard >> create [
	^ BrFrame new
]

{ #category : 'testing' }
GtLAbsentHomeCard >> isEmpty [
	^ true
]
