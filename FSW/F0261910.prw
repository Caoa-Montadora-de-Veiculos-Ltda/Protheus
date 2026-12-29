#Include 'TOTVS.ch'
#Include 'FwMVCDef.ch'


/*/{Protheus.doc} F0261910
ID 619 - Outras Acoes - Visualizacao Prestacao de Contas
Rotina: FINA750
@type function
@version  
@author Plinio Ribeiro
@since      26/12/2026
@params cModel  ,Character  ,FINA677=Prestacao de Contas
@return lRet    ,Logical    ,TRUE / FALSE (Se existe prestacao vinculada)
/*/
User Function F0261910(cModel)

    Local aAreas    As Array
    Local cHistor   As Character
    Local lVisual   As Logical
    Local nPresta   As Numeric
    Local nPartic   As Numeric

    Default cModel  := "VALIDA"

    If (nPresta := AT("ADT.",Upper(SE2->E2_HIST))) > 0
        nPresta += 4
    Else
        If (nPresta := AT("PC-" ,Upper(SE2->E2_HIST))) > 0
            nPresta += 3
        EndIf
    EndIf

    nPartic := AT("PART.",Upper(SE2->E2_HIST)) + 5

    If (lVisual := nPresta > 0 .And. nPartic > 5)
    
        aAreas  := {FLF->(FwGetArea()),FwGetArea()}

        FLF->(DbSetOrder(1)) //FLF_FILIAL+FLF_TIPO+FLF_PRESTA+FLF_PARTIC

        cHistor := SubStr(SE2->E2_HIST,nPresta,GetSX3Cache("FLF_PRESTA","X3_TAMANHO")) 
        cHistor += SubStr(SE2->E2_HIST,nPartic,GetSX3Cache("FLF_PARTIC","X3_TAMANHO"))

        lVisual := FLF->(DbSeek(xFilial("FLF")+"1"+cHistor))

        If cModel == "FINA677" .And. lVisual
            FWExecView("VISUALIZAR",cModel,MODEL_OPERATION_VIEW,,{||.T.})
        ElseIf lVisual
            lVisual := ValidUsr()
        EndIf

        aEval(aAreas, {|x| FwRestArea(x)})

    EndIf

Return lVisual


/*/{Protheus.doc} ValidUsr
Valida se o usuario logado tem acesso ao FINA677
@static function
@version  
@author Plinio Ribeiro
@since      26/02/2026
@return lRet    ,Logical    ,TRUE / FALSE
/*/
Static Function ValidUsr()

    Local cAlias    As Character
	Local cQuery    As Character
	Local lRet      As Logical

    If !(lRet := SuperGetMV("FS_L026191",.F.,.T.))

        cQuery  := " SELECT RD0_DTADEM "
        cQuery  += " FROM " + RetSQLTab("RD0")
        cQuery  += " WHERE D_E_L_E_T_ = ' ' "
        cQuery  += " AND RD0_FILIAL = '" + xFilial("RD0") + "' "
        cQuery  += " AND RD0_USER = '"   + __cUserId + "' "
        cQuery  += " AND RD0_MSBLQL <> '1' "
        If RD0->(FieldPos("RD0_FVIAJ")) > 0
            cQuery  += " AND RD0_FVIAJ IN ('1', '') "
        EndIf

        cAlias  := MPSysOpenQuery(ChangeQuery(cQuery))    

        If (lRet := (cAlias)->(!Eof()))
            lRet := Empty((cAlias)->RD0_DTADEM)
        EndIf

        (cAlias)->(DbCloseArea())

    EndIf

Return lRet
