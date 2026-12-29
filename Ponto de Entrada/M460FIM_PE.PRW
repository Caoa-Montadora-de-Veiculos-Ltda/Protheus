#Include "Protheus.Ch" 
#Include "TopConn.Ch" 

//------------------------------------------------------------------------------------------
/* 
{Protheus.doc} M460FIM
Ponto de Entrada Depois da Gravacao da Nota Fiscal
@author    Leonardo Miranda
@version   12.1.27
@since     07/06/2022
@param     CMV_FAT012 Liga a geração de NF automatica de entrada emergencial
*/
//------------------------------------------------------------------------------------------

User Function M460FIM()
    Local aArea      := { SF2->(FwGetArea()), VV0->(FwGetArea()), VV9->(FwGetArea()), SD2->(FwGetArea()), SC5->(FwGetArea()), SE1->(FwGetArea()), SA1->(FwGetArea()), FwGetArea() }
	Local _cProcessa    := GetMV("CMV_FAT012",,.T.)
	Local _cQuery       := ""
	Local _cTmpAlias    := GetNextAlias()
	Local _cGrpMot      := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))

	
	
	
	
	
	
	
	
	
	//Gera NumBCo transferido do  SF2460
	If findfunction("U_CMVFAT01")
        While !LockByName("M460FIMBOL", .T., .T.)
            nX := 4000
            Sleep(nX)
        EndDo
    	U_CMVFAT01()
	    UnLockByName("M460FIMBOL",.T.,.T.)
    EndIf
    
	//If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
	If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474	
        _cQuery := ""
        _cQuery += " SELECT * "
        _cQuery += " FROM "+RetSqlName("VV0")+" VV0"
        _cQuery += " WHERE  VV0.VV0_FILIAL  = '"+xFilial("VV0")+"'"
        _cQuery += " AND    VV0.VV0_NUMPED  = '"+SC5->C5_NUM+"'"
        _cQuery += " AND    VV0.D_E_L_E_T_  = ' '"

        If Select(_cTmpAlias) <> 0
            (_cTmpAlias)->(DbCloseArea())
        EndIf

        DbUseArea(.T.,"TOPCONN",TcGenQry(,,_cQuery),_cTmpAlias,.F.,.T.)

        If (_cTmpAlias)->(!Eof())
            VV0->(DbGoTo((_cTmpAlias)->R_E_C_N_O_))
            VV9->(DbSetOrder(1))
            If VV9->(Dbseek(xfilial("VV0")+VV0->VV0_NUMTRA))
                VV9->(RecLock("VV9",.F.))
                VV9->VV9_XUMNFI := SF2->F2_DOC
                VV9->(MsUnLock())
            EndIf
        EndIf

        If Select(_cTmpAlias) <> 0
            (_cTmpAlias)->(DbCloseArea())
        EndIf
    else 

        IF  _cProcessa 

            If FindFunction("U_ZFATF018")
                U_ZFATF018()
            EndIf

        ENDIF
        
    EndIf

    //Função para gravar o historico no título - E1_HIST|E2_HIST
    U_EVSHISTOR(FunName())

    //Define o TP SAP de acordo com a natureza - Chamado 000291/000541
	If ExistBlock("F0129101")                    
		U_F0129101(FUNNAME())
	Endif

    //MIT044/GAP019 (ID213) - 3.09: Devolucao e Compensacao Automatica -
    //identifica se a NF finalizada e uma devolucao (TES com F4_TIPO='E'
    //misturado em documento de saida) e, se for, valida a situacao
    //bancaria do titulo original antes de deixa-lo apto a compensacao
    //automatica pelo F.13 (ID64MIT), que nao faz essa validacao sozinho.
    If U_C68EHDEV()
        U_C68VALDV()
    EndIf

    AEval(aArea, {|area| FwRestArea(area)})
Return()
