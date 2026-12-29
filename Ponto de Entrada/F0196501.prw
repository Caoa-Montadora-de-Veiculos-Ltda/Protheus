#Include "TOTVS.ch"
#INCLUDE "TOPCONN.CH"

/*
* Função.......: F0196501
* Parâmetros...: 
* Retorno......: 
* Objetivo.....: Validar exclusão de um titulo gerado pelo Dealernet
* Responsável..: Gilvan Reis
* Data.........: 17/11/2026
* @history 18/12/2026; Wanderley M Silva; Chamado 001078 - RA gerado pela FEBA herda o prefixo PVM do titulo e nao pergunta mais
*/
User Function F0196501()

    Local aRecno   := {}
    Local lRet     := .T.
    Local aAreaSE1 := FWGetArea("SE1")
    Local aAreaP45 := FWGetArea("P45")

    //Chamado 001078 - o RA gerado pela FEBA nao e MEMO nem titulo do Dealernet, mesmo com o prefixo PVM
    If !Empty(E1_XIDP45) .OR. (AllTrim(E1_PREFIXO) == "PVM" .AND. !fRAFeba())

        IF FWAlertYesNo("Este título é do tipo MEMO (origem Protheus) ou foi gerado pela integração com o DealerNet. Deseja prosseguir com a exclusão?","INTEGRAÇÃO") 
    
            Pergunte("FIN040",.F.) 

            IF !Empty(E1_XIDP45) .AND. MV_PAR03 == 2 //Titulo gerado pelo Dealernet e contabilizacao offline- Verifica a parte contabil

                Processa({|| aRecno := fRetRec(E1_XIDP45) }, 'Buscando o documento Dealernet...') 

                if aRecno[2] > 0

                    dbSelectArea("P45")
                    P45->( dbGoto( aRecno[2] ) )

                    If Alltrim(P45->P45_CODESP) == "F" //Memo nao gera lancamento contabil
                        lRet := .T.
                    Else
                        Processa({|| lRet := fEstCT2(E1_XIDP45, E1_XINTEG, E1_VALOR) }, 'Gerando estorno contábil...')
                    Endif
                EndIf

            Else
                lRet := .T.
            Endif
        Else
            lRet := .F.
        Endif
    else
        lRet := .T.
    Endif

    FWRestArea(aAreaSE1) 
	FWRestArea(aAreaP45)

Return lRet

/*/{Protheus.doc} fRAFeba

	Chamado 001078 - Indica se o titulo posicionado na SE1 e um RA gerado pela FEBA
	(Gestao de Creditos), pelo vinculo gravado na ocorrencia (ZI1_IDRA = filial + prefixo +
	numero + parcela + tipo). RA PVM sem esse vinculo continua com a pergunta.

	@author Wanderley M Silva
	@since 18/12/2026
	@return logical, .T. quando o RA foi gerado pela FEBA
*/
Static Function fRAFeba()

    Local aArea     := FWGetArea()
    Local cAliasZI1 := GetNextAlias()
    Local cIdRA     := ""
    Local nTam      := GetSX3Cache("ZI1_IDRA", "X3_TAMANHO")
    Local lRet      := .F.

    //Sem o campo do vinculo no dicionario (ambiente sem a FEBA) vale a regra antiga
    If AllTrim(SE1->E1_TIPO) <> "RA" .OR. Empty(nTam)
        Return .F.
    Endif

    cIdRA := PadR(SE1->(E1_FILIAL + E1_PREFIXO + E1_NUM + E1_PARCELA + E1_TIPO), nTam)

    BeginSQL Alias cAliasZI1

        SELECT ZI1.R_E_C_N_O_ AS RECZI1

        FROM %table:ZI1% ZI1

        WHERE ZI1.ZI1_IDRA = %Exp:cIdRA%
        AND ZI1.%notdel%

    EndSQL

    lRet := (cAliasZI1)->(!EoF())

    (cAliasZI1)->(DbCloseArea())
    FWRestArea(aArea)

Return lRet

/*/{Protheus.doc} fRetRec

	Posiciona no documento do Dealernet

	@author Gilvan Reis
	@since 18/11/2026
*/
Static Function fRetRec(cXP45ID)

    Local aRet
    Local cAliasRec	:= GetNextAlias()

	BeginSQL Alias cAliasRec
    
        SELECT P45.R_E_C_N_O_ AS RECP45,
               ZZT.R_E_C_N_O_ AS RECZZT 

        FROM %table:P45% P45
        
            INNER JOIN %table:ZZT% ZZT ON ZZT.ZZT_ID = P45.P45_IDZZT

        WHERE P45_FILIAL = %xfilial:P45% 
        AND P45_ID       = %Exp:cXP45ID%
        AND P45.%notdel%

    EndSQL

    IF (cAliasRec)->(!EoF())
        
        aRet := {(cAliasRec)->RECZZT,;
                 (cAliasRec)->RECP45}
    Else
        aRet := {0,;
                 0 }
    Endif 

    (cAliasRec)->(DbCloseArea())

Return aRet

/*/{Protheus.doc} fRetRec

	Gera estorno de lacamento contabil gerado pelo Dealernet

	@author Gilvan Reis
	@since 18/11/2026
*/
Static Function fEstCT2(_XP45ID, _XINTEG ,nValor)

    Local aArea      := GetArea()
    Local aCab       := {}
    Local aItens     := {}
    Local aLinha     := {}
    Local cTipoNovo  := ""
    Local cDebNovo   := ""
    Local cCredNovo  := ""
    Local cHistEst   := ""
    Local cTxtOri    := ""     
    Local cLtOrig    := "" 
    Local cSubLt     := ""
    Local cDocOrig   := "" 
    Local cIdOrig    := "" 
    Local lRetCt2    := .T.
    Local cRetUsr    := ""
    Local nlinha     := 0
    Local cAliasCT2	 := GetNextAlias()
    Local dDtOrig    
    
    Private lMsErroAuto := .F.
    
    cRetUsr         := SuperGetMV( "FS_DLRNETU" ,.F.    ,"000000")
    cProcess        := "01" //CONTAS A RECEBER
	cTipo           := "2"  //CANCELAMENTO OU ESTORNO
	cChaveP18       := FWxFilial("P18") + cRetUsr + cProcess + cTipo

	P18->( dbSetOrder(2))
	if P18->( msSeek( cChaveP18 ) ) 

        DbSelectArea("CT2")
        CT2->(DbOrderNickName("XIDEALER"))

        If CT2->(DbSeek(xFilial("CT2") + _XP45ID))

            dDtOrig    := DTOS(CT2->CT2_DATA)
            cLtOrig    := CT2->CT2_LOTE 
            cSubLt     := CT2->CT2_SBLOTE 
            cDocOrig   := CT2->CT2_DOC  
            cIdOrig    := Alltrim(_XINTEG) 
            
            //Cabeçalho (CT2)
            aAdd(aCab,  {"DDATALANC"     	,CT2->CT2_DATA     	,NIL	} )			
            aAdd(aCab,  {"CLOTE"        	,P18->P18_LOTE     	,NIL	} )
            aAdd(aCab,  {"CPADRAO"      	,""               	,NIL	} )
            aAdd(aCab,  {"NTOTINF"      	,0                	,NIL	} )
            aAdd(aCab,  {"NTOTINFLOT"   	,0                	,NIL	} )

            cAliasCT2	:= GetNextAlias()

            //Seleciona os lançamentos contabeis para inverter as partidas
	        BeginSQL Alias cAliasCT2

                SELECT *  
                FROM %table:CT2% CT2

                WHERE CT2_FILIAL = %xfilial:CT2% 

                AND CT2_DATA   = %Exp:dDtOrig%
                AND CT2_LOTE   = %Exp:cLtOrig%
                AND CT2_SBLOTE = %Exp:cSubLt%
                AND CT2_XIDRTD = %Exp:cIdOrig%

            EndSQL

            While (cAliasCT2)->(!Eof())

                If (cAliasCT2)->CT2_DC $ "1|2" .AND. (cAliasCT2)->CT2_VALOR  == nValor
                                        
                    Do Case

                        Case (cAliasCT2)->CT2_DC == "1" // Original era Débito -> Vira Crédito
                       
                            cTipoNovo := "2"
                            cDebNovo  := ""
                            cCredNovo := (cAliasCT2)->CT2_DEBITO
                         
                        Case (cAliasCT2)->CT2_DC == "2" // Original era Crédito -> Vira Débito

                            cTipoNovo := "1"
                            cDebNovo  := (cAliasCT2)->CT2_CREDIT
                            cCredNovo := ""
                    EndCase

                    cHistEst := "Estorno realizado por exclusão de titulo via FINA040" 
                    cTxtOri	 := "Dealernet Exclusao SE1 - " + FWTimeStamp(2)		        

                    nlinha++
                    aLinha := {}
                    aAdd(aLinha, {"CT2_FILIAL", xFilial("CT2")           , Nil})
                    aAdd(aLinha, {"CT2_LINHA" , padl(nlinha,3,"0")       , Nil})
                    aAdd(aLinha, {"CT2_MOEDLC", (cAliasCT2)->CT2_MOEDLC  , Nil})
                    aAdd(aLinha, {"CT2_DC"    , cTipoNovo                , Nil})
                    aAdd(aLinha, {"CT2_DEBITO", cDebNovo                 , Nil})
                    aAdd(aLinha, {"CT2_CREDIT", cCredNovo                , Nil})
                    aAdd(aLinha, {"CT2_VALOR" , (cAliasCT2)->CT2_VALOR   , Nil})
                    aAdd(aLinha, {"CT2_HIST"  , Left(cHistEst, 40)       , Nil})
                                        
                    aAdd(aLinha, {"CT2_CCD"   , (cAliasCT2)->CT2_CCC     , Nil})
                    aAdd(aLinha, {"CT2_CCC"   , (cAliasCT2)->CT2_CCD     , Nil})
                    aAdd(aLinha, {"CT2_ITEMD" , (cAliasCT2)->CT2_ITEMC   , Nil})
                    aAdd(aLinha, {"CT2_ITEMC" , (cAliasCT2)->CT2_ITEMD   , Nil})
                    aAdd(aLinha, {"CT2_CLVLDB", (cAliasCT2)->CT2_CLVLCR  , Nil})
                    aAdd(aLinha, {"CT2_CLVLCR", (cAliasCT2)->CT2_CLVLDB  , Nil})
                    
                    aAdd(aLinha, {"CT2_ORIGEM", cTxtOri	         , Nil})
                    aAdd(aLinha, {"CT2_TPSALD", (cAliasCT2)->CT2_TPSALD  , Nil})

                    aAdd(aItens, aLinha)
                EndIf

                (cAliasCT2)->(DbSkip())
            
            EndDo

            (cAliasCT2)->(DbCloseArea())

            If Len(aItens) > 0
                MSExecAuto({|x,y,z| CTBA102(x,y,z)}, aCab, aItens, 3)

                If lMsErroAuto
                    MostraErro()
                    lRetCt2 := .F.
                Else
                    FWAlertSuccess("Lançamento contabil estornado com sucesso", "Estorno Contábil")
                    lRetCt2 := .T.
                EndIf
            EndIf
        Else
            FWAlertError("Lançamento original não encontrado na CT2. PROCESSO ABORTADO", "Atenção")
            lRetCt2 := .F.
        EndIf
    Else
        FWAlertError("Não foi possivel definir um lote para o lançamento contabil de estorno. PROCESSO ABORTADO","LOTE ESTORNO")
        lRetCt2 := .F.
    Endif

    RestArea(aArea)

Return lRetCt2
