#INCLUDE "Protheus.ch"
#INCLUDE "TOPCONN.CH"

/*/{Protheus.doc} ZJOBEA
Schedule utilizado para processar Compensasão de Estorno Autoware.
@type userfunction
@author EDUARDO FIILHO | TOTVS - HUB
@since 20/10/2025
@version 12.1.2410
/*/
User Function ZJOBEA(aParam)

    Local cEmpJob       := aParam[1]
    Local cFilJob       := aParam[2]
    Local lOpenEnv      := .F.
    Local cSemaforo     := ""
    
    IF Empty(Alltrim(cEmpJob)) .OR. ( cEmpJob == Nil )
        Return Nil
    Endif 

    If Empty(Alltrim(cFilJob)) .OR. ( cFilJob == Nil )
        Return Nil
    Endif 

    If Type("cEmpAnt") == "U" .or. Type("cFilAnt") == "U"
        //RpcSetType( 3 )
        lOpenEnv := .T.
        //PCCRFO - 13/11/2026 - Chamado 000963
        RpcSetEnv(cEmpJob,cFilJob) //,,,,GetEnvServer(),{ })
    Endif 

    cSemaforo   := "ZJOBEA" + cEmpAnt + cFilAnt

    If LockByName(cSemaforo, .T., .F.) // Semaforo - aguarda uso exclusivo da rotina
        
        fEstornoEA(cFilJob) //Estorna Titulos "EA" - Estorno Autoware
        UnlockByName(cSemaforo, .T., .F., .F.) // libera semaforo

    ENDIF
    
    If lOpenEnv
        RpcClearEnv()
    Endif

Return(Nil)

/*/{Protheus.doc} fEstornoEA
    Estorna Titulos "EA" - Estorno Autoware
@type       function
@author     EDUARDO FIILHO | TOTVS - HUB
@since      20/10/2025
@version 1.0
@param      cFilTit, caracter, Filial logada
@return     Nil
/*/
Static Function fEstornoEA(cFilTit)

    Local cQuery        as Character
    Local cAlias        := GetNextAlias()
    Local cTipoTit      := PadR(GetMV("MV_TPDOCAW"),TamSX3("E2_TIPO")[1])
    Local aAreaSE2      := SE2->(FWGetArea())

    cQuery := " SELECT "
    cQuery += " SE2.R_E_C_N_O_  AS SE2RECNO, "
    cQuery += " SE2.E2_PREFIXO  AS PREFIXO, "
    cQuery += " SE2.E2_NUM      AS NUMERO, " 
    cQuery += " SE2.E2_PARCELA  AS PARCELA, "
    cQuery += " SE2.E2_TIPO     AS TIPO, "
    cQuery += " SE2.E2_FORNECE  AS FORNECE, "
    cQuery += " SE2.E2_LOJA     AS LOJA "
    cQuery += " FROM " + RetSQLName("SE2") + " SE2 "
    cQuery += " WHERE 1=1 "
    cQuery += " AND SE2.D_E_L_E_T_ = ' ' "
    cQuery += " AND SE2.E2_FILIAL = '"+Substr(cFilTit,1,4)+"'"   
    cQuery += " AND SE2.E2_SALDO > 0 "
    cQuery += " AND SE2.E2_BAIXA = ' ' "
    cQuery += " AND SE2.E2_MOVIMEN = ' ' "
    // --------------- FILTROS ESPECIFICOS AUTOWARE --------------- //
    cQuery += " AND SE2.E2_XIDAW > 0 "              // ID INTEGRACAI AUTOWARE
    cQuery += " AND SE2.E2_ORIGEM = 'AUTOWARE' "    // ORIGEM DO TITULO - INTEGRACAO AUTOWARE
    cQuery += " AND SE2.E2_TIPO = 'NDF' "           // TITULO DO ESTORNO
    cQuery += " AND SE2.E2_XTPSAP = 'EA' "          // EA - ESTORNO AUTOWARE

    cAlias := MpSysOpenQuery(cQuery)

    //verifica se o titulo existe
    If !(cAlias)->(EoF())

        SE2->(dbSetOrder(1)) //E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA
        While (cAlias)->(!Eof())   
            //Encontra o titulo com o tipo informado no parametro para compensar
            If SE2->(dbSeek( xFilial("SE2") + (cAlias)->PREFIXO + (cAlias)->NUMERO + (cAlias)->PARCELA + cTipoTit + (cAlias)->FORNECE + (cAlias)->LOJA ))
                xCmpCP(SE2->(RECNO()),(cAlias)->SE2RECNO)
            EndIf

            (cAlias)->(dBskip())
        EndDo

    ENDIF

    (cAlias)->(DbCloseArea())
    FWRestArea(aAreaSE2)

Return

/*/{Protheus.doc} fEstornoEA
    Rotina que faz a compensação do titulo com o tipo informado no parametro
@type       function
@author     EDUARDO FIILHO | TOTVS - HUB
@since      20/10/2025
@version 1.0
@param      cFilTit, caracter, Filial logada
@return     Nil
/*/
Static function xCmpCP(nRecTit,nRecComp)

    Local aRecTit   as Array
    Local aRecComp  as Array
    Local lOK       as Logical
    Local cMsg      as Character

    aRecTit := { nRecTit }
    aRecComp:= { nRecComp }

    //Pergunte informada no terceiro parametro da rotina FinCmpAut
    //variáveis private se contabiliza, aglutina e digita     
    Pergunte("AFI340", .F.)
    lContabiliza    := MV_PAR11 == 1 
    lAglutina       := MV_PAR08 == 1
    lDigita         := MV_PAR09 == 1

    //Rotina automática de compensação de estorno contas a pagar        
    lOK := FinCmpAut(aRecTit, aRecComp, {}, Nil, {},, Date(),  SE2->E2_TXMOEDA,SE2->E2_TXMOEDA, 0, 0, {}, {}, .F.)

    If !lOK
        cMsg := "Não foi possível a compensação do titulo NDF gerado."
        U_FsConOut(cMsg)
        Return
    EndIf

Return nil
/*/{Protheus.doc} FsConOut

Efetua um log no console.log
Para não ocorrer muitos CodeSmells no Code Analysis

@type function
@version  
@author Ronaldo Dantas
@since 03/11/2025
@param cLog, character, param_description
@return variant, return_description
/*/
User Function FsConOut( cLog )

	ConOut( cLog ) 

Return NIL
