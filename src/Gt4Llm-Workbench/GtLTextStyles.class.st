"
I am the one place for the looks of the workbench's small texts: captions, grey hints, notes and labels.

The form, its fields, the rows, the cards and the pages build their texts with my class-side aptitudes ({{gtMethod:GtLTextStyles class>>#captionAptitude}}, {{gtMethod:GtLTextStyles class>>#hintAptitude}}, {{gtMethod:GtLTextStyles class>>#noteAptitude}}, {{gtMethod:GtLTextStyles class>>#greyLabelAptitude}}, {{gtMethod:GtLTextStyles class>>#greyLabelAptitudeOfSize:}}, {{gtMethod:GtLTextStyles class>>#greyTextAptitudeOfSize:}}) and {{gtMethod:GtLTextStyles class>>#captionText:hint:}}; a text that is grey only in part takes {{gtMethod:GtLTextStyles class>>#hintColor}}, or {{gtMethod:GtLTextStyles class>>#detailColor}} for the details beside a title. So one change of a look reaches all of them, as {{gtMethod:GtLWorkbenchRepositoryExamples>>#theWorkbenchTextsTakeTheirGreyFromTheTextStyles}} checks. A grey that is no look of a text (a background, a border, a bar of a chart, the colour of a state) is the element's own, and so are the texts of the packages below the workbench (Host, Operations, the agent image's package), which cannot send to me. Grey is for what explains; red stays for problems and the status colours stay reserved ({{gtClass:GtLStatusBadge}}).
"
Class {
	#name : 'GtLTextStyles',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'aptitudes' }
GtLTextStyles class >> captionAptitude [
	"A caption over a field: bold, 12 points."

	^ BrGlamorousLabelAptitude new
		bold;
		fontSize: 12
]

{ #category : 'text' }
GtLTextStyles class >> captionText: aString hint: aHint [
	"A short caption in bold and the rule of its field as a grey hint after it."

	^ aString asRopedText bold
		, (('  ' , aHint) asRopedText
				foreground: self hintColor;
				yourself)
]

{ #category : 'colours' }
GtLTextStyles class >> detailColor [
	"The dark grey of the details beside a title: the state line of a row, the summary of a header, a tool call's summary, a turn's preview. It reads more than a hint."

	^ Color darkGray
]

{ #category : 'aptitudes' }
GtLTextStyles class >> greyEditorAptitude [
	"A grey read-only text of the regular size: an empty state."

	^ BrGlamorousRegularEditorAptitude new foreground: self hintColor
]

{ #category : 'aptitudes' }
GtLTextStyles class >> greyHeadingAptitude [
	"A bold grey label over a list: the count of the work sessions, a category."

	^ BrGlamorousLabelAptitude new
		bold;
		foreground: self hintColor
]

{ #category : 'aptitudes' }
GtLTextStyles class >> greyLabelAptitude [
	"A grey label of the regular size: counts, axis texts, empty states."

	^ BrGlamorousLabelAptitude new foreground: self hintColor
]

{ #category : 'aptitudes' }
GtLTextStyles class >> greyLabelAptitudeOfSize: aNumber [
	"A grey label of aNumber points: the information of a row, a card or a turn, a caption beside its choices, a tick of the timeline."

	^ BrGlamorousLabelAptitude new
		fontSize: aNumber;
		foreground: self hintColor
]

{ #category : 'aptitudes' }
GtLTextStyles class >> greyTextAptitudeOfSize: aNumber [
	"A grey read-only text of aNumber points, wrapping: the detail of a card, a caption of a turn, an empty chat."

	^ BrGlamorousRegularEditorAptitude new
		fontSize: aNumber;
		foreground: self hintColor
]

{ #category : 'aptitudes' }
GtLTextStyles class >> hintAptitude [
	"A grey read-only text of 12 points that explains a choice or a value."

	^ BrGlamorousRegularEditorAptitude new
		fontSize: 12;
		foreground: self hintColor
]

{ #category : 'aptitudes' }
GtLTextStyles class >> hintCaptionAptitude [
	"A caption whose text brings its bold and grey parts (captionText:hint:)."

	^ BrGlamorousLabelAptitude new fontSize: 12
]

{ #category : 'aptitudes' }
GtLTextStyles class >> hintCaptionAptitudeOfEditor [
	"The caption of a box whose text may be long, so it wraps: bold, 12 points."

	^ BrGlamorousRegularEditorAptitude new
		bold;
		fontSize: 12
]

{ #category : 'colours' }
GtLTextStyles class >> hintColor [
	^ Color gray
]

{ #category : 'text' }
GtLTextStyles class >> hintText: aString [
	"aString as a grey text inside another text."

	^ aString asRopedText foreground: self hintColor
]

{ #category : 'aptitudes' }
GtLTextStyles class >> noteAptitude [
	"A small grey note under a field: what a button did, which folder is in use."

	^ BrGlamorousRegularEditorAptitude new
		fontSize: 11;
		foreground: self hintColor
]

{ #category : 'aptitudes' }
GtLTextStyles class >> problemAptitude [
	"A problem that refuses an action: red, 12 points."

	^ BrGlamorousRegularEditorAptitude new
		fontSize: 12;
		foreground: Color red
]

{ #category : 'aptitudes' }
GtLTextStyles class >> stateNoteAptitude [
	"The small grey note under a header that says why the workbench refuses to act (GtLWorkbench>>#stateNote)."

	^ BrGlamorousRegularEditorAptitude new
		glamorousRegularSmallSize;
		foreground: self hintColor
]

{ #category : 'aptitudes' }
GtLTextStyles class >> textAptitude [
	"A read-only text of 12 points, in the text colour: a status line beside its buttons."

	^ BrGlamorousRegularEditorAptitude new fontSize: 12
]
