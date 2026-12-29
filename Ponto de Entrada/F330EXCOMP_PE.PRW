#Include "Protheus.ch"
#include "rwmake.ch"
#include "tbiconn.ch"

/*/F330EXCOMP 
O ponto de entrada F330EXCOMP  Validaç?o adicional do Estorno de Compensaç?o.
Author : Alan Oliveira  
Since  : 27/11/2025 
Link   : https://tdn.totvs.com/pages/releaseview.action?pageId=6071473
/*/
User Function F330EXCOMP()

    Local aArea     := FwGetArea()
    Local aAreaSE1  := SE1->(FwGetArea())
    Local cFilOri  := xFilial("SE1")
    Local cQuery   := ""
    Local nNumtit     := 0
    Local lRET      := .T.
    Local nRecOrSE1  := SE1->(RECNO())
    Local cChaveSE1 := "CR"+cPrefixo+cNum+cParcela+"NCC"
    Local cCodRaz  := ""
	
	Local aTit	 := aClone(ParamIxb[1])
    Local aReg	 := aClone(ParamIxb[2])    
    Local nOpcao := ParamIxb[3]    
    Local nX     := 0

    //---- INICIO  - TRATATIVAS ESTORNO COMPENSAÇÃO DEALERNET -----//

	//aTit - corresponde aos títulos marcados para estorno/exclusão da compensação.
    //aReg - armazena o recno de cada registro na tabela SE5 com relação à compensação
	If Len(aTit) > 0 .And. Len(aReg) > 0
		For nX := 1 To Len(aTit)
			If nOpcao == 5 .or. nOpcao == 4	
				DbSelectArea("SE1")
				SE1->(DbSetOrder(1))
				If DbSeek(xFilial("SE1")+aTit[nX][1]+aTit[nX][2]+aTit[nX][3]+aTit[nX][4])            
					If !Empty(SE1->E1_XIDP45)
						lRET := fEstP45(SE1->E1_XIDP45) //Se estorna a compensação estorna tambem a liquidação enviada ao dealernet
					Endif
				Endif
			Endif
		Next	
	EndIf
	
    //---- FIM  - TRATATIVAS ESTORNO COMPENSAÇÃO DEALERNET -----//

    cCodRaz:= VerCodRaz(cFilOri,cPrefixo, cNum, cParcela,cCliente, cLoja,cTipoTit)

    //Apenas prossegue se o CODRAZ for Iugal a F
    If cCodRaz <> "F"    
        Return lRET
    Endif

    //Contador de Registros
    cQuery  := "SELECT NVL(SE1.R_E_C_N_O_,0) NUMERO FROM "+RetSqlName("SE1") + " SE1 WHERE SE1.E1_FILIAL = '"+cFilial+"' AND SE1.E1_TITPAI = '"+cChaveSE1+"' "
    cQuery  += "AND D_E_L_E_T_ = ' ' "
    nNumtit    := MPSysExecScalar(cQuery,"NUMERO")

    If nNumtit > 0

        SE1->(DbGoTo(nNumtit))

        If SE1->E1_SALDO > 0
            SE1->(RecLock("SE1",.F.))
                SE1->(DbDelete())
            SE1->(MsUnLock())	     
            
            If !isblind()   
                FWAlertSuccess("NCC Excluida com sucesso.", "PE.F330EXCOMP")
            Endif
        Else
            If !isblind()   
                FWAlertError("N?o é possível excluir a NCC, pois o saldo é zero.", "PE.F330EXCOMP") 
            Endif
            lRET := .F.       
        EndIf

    Endif

    //Volta para o registro original   
    SE1->(DbGoTo(nRecOrSE1))

    FWRestArea(aAreaSE1)
    FWRestArea(aArea)

Return lRET

/*
Verifica se CODRAZ do título compensado é to tipo F 
*/
Static Function VerCodRaz(cFilOri,cPrefixo, cNum, cParcela,cCliente, cLoja,cTipoOr)

    Local cQuery   := ""
    Local cTipoRaz := ""

    //Contador de Registros
    cQuery  := "SELECT NVL(SE1.E1_XCODRAZ,'') XCODRAZ FROM "+RetSqlName("SE1") + " SE1 WHERE SE1.E1_FILIAL = '"+cFilial+"' AND SE1.E1_PREFIXO = '"+cPrefixo+"' "
    cQuery  += "AND SE1.E1_NUM = '"+cNum+"' AND SE1.E1_PARCELA = '"+cParcela+"' AND SE1.E1_CLIENTE = '"+cCliente+"' AND SE1.E1_LOJA = '"+cLoja+"' AND SE1.E1_TIPO = '"+cTipoOr+"' "
    cQuery  += "AND D_E_L_E_T_ = ' ' AND SE1.E1_XCODRAZ = 'F' "   
    cTipoRaz:= MPSysExecScalar(cQuery,"XCODRAZ")

Return cTipoRaz


/*/{Protheus.doc} fEstP45
    Estorna e ajusta status do titulo na P45 - Dealernet
    @type  Static Function
    @author Gilvan Reis
    @since 24/10/2026
    @see (links_or_references)
    /*/
Static Function fEstP45(_IdP45)

    Local aArea    := GetArea()    
    Local cAlias1  := GetNextAlias()
    Local cAlias2  := GetNextAlias()
    Local cQuery   := ""

    cQuery := " SELECT  P45.R_E_C_N_O_ AS RECP45 FROM " + RetSqlName("P45") + " P45 "
    cQuery += " WHERE P45_IDSE1 = '"+_IdP45+"'
    cQuery += " AND D_E_L_E_T_ = ' ' "
    
    cAlias1 := MPSysOpenQuery(cQuery)

    IF (cAlias1)->( !EoF() )

 	    P45->( dbGoTo((cAlias1)->RECP45) )
        
        cIdExt := P45->P45_IDEXTE 

        RecLock("P45", .F.)
            DbDelete() //Deleto o registro de liquidação gerado na P45
        P45->(MsUnlock())
        
        cQuery := " SELECT P45.R_E_C_N_O_ AS RECP45 FROM " + RetSqlName("P45") + " P45 " 
        cQuery += " WHERE P45_IDEXTE = '"+cIdExt+"' 
        cQuery += " AND P45_TPLIN IN ('1','2') "             
        cQuery += " AND D_E_L_E_T_ = ' '

        cAlias2 := MPSysOpenQuery(cQuery)

        IF (cAlias2)->( !EoF() )

            P45->( dbGoTo((cAlias2)->RECP45) ) 

            RecLock( "P45"  ,.F. )                 
                P45->P45_LIQUID := "" //Limpo este campo do tit pai para nova liquidacao caso seja baixado novamente
            P45->( msUnLock() )

        EndIf
    
        (cAlias2)->(DbCloseArea())
        
    Endif

    (cAlias1)->(DbCloseArea())

    RestArea(aArea)
    
Return .T.
