#Include "Totvs.ch"


User Function WMSQENES()
Local cQuery    := PARAMIXB[1]
Local cTm       := ""
Local cExpDe 	:= " AND SBE.D_E_L_E_T_ = ' '"
Local cExpPara	:= " AND SBE.BE_LOCALIZ = 'BACKFLUSH' AND SBE.D_E_L_E_T_ = ' ' "

if type('__cTm') == 'C'
    cTm := __cTm
endif

iF cTm == '007'
    cQuery := StrTran(cQuery, cExpDe, cExpPara)
EndIf

Return cQuery
