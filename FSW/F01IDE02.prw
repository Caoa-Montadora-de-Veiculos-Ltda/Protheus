#INCLUDE "TOPCONN.CH"
#include "rwmake.ch"       
#INCLUDE "ap5mail.ch"
#INCLUDE "TBICONN.CH"
#include "PROTHEUS.CH"
#INCLUDE "totvs.ch"
#include "Fileio.ch"

#DEFINE F_BLOCK 1024    // Define o bloco de Bytes a serem gravados

/*/{Protheus.doc} F01IDE02

Importa NF's de entrada DEALERNET

@author Gilvan
@since 09/06/2025

@history 04/11/2026, Edson Bella, Formulario proprio (F1_FORMUL, F3_FORMUL e FT_FORMUL) passa a ser
         gravado conforme o campo P25_FORMUL (S=Sim, demais=N), via UPDATE apos o MATA910
         (o ExecAuto nao grava o F1_FORMUL enviado). Funcao fGetFormul criada.
@history 05/11/2026, Edson Bella, Documento com P25_FORMUL = S e P25_CANC = S passa a ser excluido
         pelo MATA910 (opcao 5) e a data P25_DATA e gravada como data de cancelamento em
         F3_DTCANC e FT_DTCANC. Funcao fCancNF criada.
@history 05/11/2026, Edson Bella, Cancelamento processado com sucesso exclui o registro anterior do
         documento na P25 e na P26 (importacao original). Funcao fDelAnt criada.
@history 06/11/2026, Edson Bella, Cancelamento: fornecedor/loja limpos a cada documento, busca da NF
         sem o tipo quando nao localizada pela chave completa, log com a chave pesquisada e
         tratamento de retorno vazio/invalido para nao deixar o P25_LOGIMP em branco.
@history 09/11/2026, Edson Bella, Cancelamento de NF que nao existe no Protheus: inclui a NF pelo MATA910
         (opcao 3) com os mesmos acertos da inclusao normal (funcao fAtuNF) e em seguida exclui
         (opcao 5), tudo na mesma transacao. Se a exclusao falhar, a inclusao e desfeita.
@history 09/11/2026, Edson Bella, fGrvInteg e U_fIntegJob: checagem "NF ja existe" volta a impedir a
         inclusao (_lcontinua). O lcontinua das validacoes dos itens continua sem bloquear a inclusao,
         pois fica .F. sempre que o produto ja existe (aRetPrd[4] == 4).
@history 09/11/2026, Edson Bella, Cancelamento de NF inexistente: inclusao bloqueada somente quando o
         fornecedor/cliente nao for localizado (antes tambem bloqueava pelo lcontinua dos itens).
@history 18/11/2026, Joni (TOTVS), Chamado 000981: a integracao caia com error.log (ORA-00001 na chave unica
         da SD1, SD1010_UNQ) quando ja havia item gravado na SD1 com a mesma chave da nota (filial, documento,
         serie, cliente/fornecedor, loja, item) sem o cabecalho localizado pela checagem da SF1. Antes do
         MATA910 (fGrvInteg, U_fIntegJob e inclusao do fCancNF), a funcao fJaExiste confere por SQL a SF1
         (sem o tipo) e a SD1 da mesma chave e os itens repetidos na propria nota; se houver, a nota fica com
         erro na P25 (log explicando) e a integracao segue para as proximas notas. SF1 na ordem 1 na checagem.
@history 25/11/2026, Joni (TOTVS), Chamado 001006: a especie da nota (F1_ESPECIE, F3_ESPECIE e FT_ESPECIE) passa a
         vir do cadastro de especies (tabela 42 do SX5) pelo modelo da chave de acesso (posicoes 21 e 22), com o
         modelo de cada especie dado pela funcao padrao AModNot (ex.: 55 = SPED, 57 = CTE, 65 = NFCE, 67 = CTEOS).
         Antes era um CASE fixo (55 = SPED, 57 = CTE, 65 = NFSE e qualquer outro modelo = NFE). A chave e lida so
         com os digitos (sem espaco ou aspas). Sem chave valida (44 digitos) ou com modelo sem especie no cadastro,
         fica a especie enviada pelo DealerNet (P25_ESPECI) se ela existir no cadastro, senao NFE, como antes.
         O log da P25 (P25_LOGIMP) mostra a especie gravada e o motivo. Funcao fGetEspec.
*/
User function F01IDE02(aEmpSel)

Local   aArea     := FWGetArea()
PRivate ljob      := IsBlind() 
Private aHeadSF1  := {} 
Private aDataIte  := {}
Private aColsSD1  := {}
Private lcontinua := .T.
Private cDevCfop  := ""
Private cFornEx   := ""
Private cLojaEx   := ""
Private cLogRet   := ""
Private _Fornece  := ""
Private _Loja     := ""
Private _cEspeci  := ""
Private cEmpNew   := ""
Private cFilNew   := ""
Private _dtDigit 
Private _dtEmiss
Private oDlg
Private oSay1
Private oChkObj1 
Private oChkObj2
Private lChkObj1    := .F. 
Private lChkObj2    := .F.  
Private nRecFiltP25 := 0
Private oFontPadrao := TFont():New('Tahoma', , -12)

Default aEmpSel     := {"01","2010022001"}

If ljob//Schedule

    fMsgCnsle("[F01IDE02] JOB importacao de notas DEALERNET iniciado")

	If select('SX6') > 0

		RpcClearEnv()

	EndIf
                
	PREPARE ENVIRONMENT EMPRESA aEmpSel[1] FILIAL aEmpSel[2] MODULO "COM"

    fGetPend(ljob) //Busca as notas pendentes de importacao

Else

    DEFINE MSDIALOG oDlg TITLE "Processa integração" From 0,0 To 210,630 PIXEL

    @006,006 SAY    oSay1       PROMPT "- Esta rotina tem a finalidade de realizar a integração de notas de entrada DEALERNET." SIZE 250, 010 PIXEL OF oDlg 
    @018,006 SAY    oSay1       PROMPT "- Serão processados os dados das tabelas intermediarias P25/P26" SIZE 250, 010 PIXEL OF oDlg 

    oChkObj2 := TCheckBox():New(034,010,'Envia Log de integração? (MV_MAILDEA)'   , {|u| Iif(PCount() > 0 , lChkObj1 := u, lChkObj1)},oDlg, 150,006,,,oFontPadrao,,,,,.T.,,,)
    oChkObj2 := TCheckBox():New(050,010,'Reprocessa notas com erro de integração?', {|u| Iif(PCount() > 0 , lChkObj2 := u, lChkObj2)},oDlg, 150,006,,,oFontPadrao,,,,,.T.,,,)
        
    @080,080 BUTTON "Processar" SIZE 060,015 PIXEL OF oDlg ACTION ( Processa({||  fGetPend(ljob)}, "Importando, aguarde...") ) 
    @080,180 BUTTON "Cancelar"  SIZE 060,015 PIXEL OF oDlg ACTION oDlg:End()

    ACTIVATE MSDIALOG oDlg CENTERED

Endif

FWRestArea(aArea)

Return

/*/{Protheus.doc} fGetPend

Busca as notas pendentes de importacao do DEALERNET para o Protheus a retorna no array aNf

@author: Gilvan
@since: 09/06/2025
@Obs: campo P25_STATUS = P

*/
Static Function fGetPend(ljob)

Local cAliasCab := GetNextAlias()
Local cAliasIt  := GetNextAlias()
Local aRetorno  := {.T., ""}
Local aResut    := {}
Local aRetPrd   := {}
Local aInfProd  := {}
Local _cFilDoc  := ""
Local cTes      := ""
Local _cTipoNf  := ""
Local cDocOrig  := ""
Local cProces   := ""
Local cLogPrd   := ""
Local _cDocP25
Local cRecFilt  := ""
Local lCancela  := .F.                                      // Edson Bella - 05/11/2026 - cancelamento (FORMUL = S e CANC = S)
Local cDtCanc   := ""                                      // Edson Bella - 05/11/2026 - data do cancelamento (P25_DATA)
Local nRecP25   := 0                                        // Edson Bella - 05/11/2026 - RecNo do registro P25 em processamento
Local cMsgEsp   := ""                                       // Joni - 25/11/2026 - Chamado 001006 - especie e motivo (log da P25)

    If ljob
        lChkObj2  := .T.
    Endif

    IF lChkObj2
        cProces := '%'+ " P25.P25_STATUS IN ('P','E') " +'%' //P-Pendentes E-Erro
    Else
        cProces := '%'+ " P25.P25_STATUS = 'P' " +'%'//Somente pendente
    Endif

    If Type("nRecFiltP25") == "N" .and. nRecFiltP25 > 0
        cRecFilt := '%  P25.R_E_C_N_O_ = ' + cValToChar(Int(nRecFiltP25)) + ' %'
    Else
        cRecFilt := '%  1 = 1 %'
    EndIf

    BeginSQL alias cAliasCab

        SELECT P25.*, P25.R_E_C_N_O_ RECP25
        FROM %Table:P25% P25
                JOIN SYS_COMPANY SM0 ON SM0.M0_CGC = P25.P25_CGCCAO
                                    AND SM0.%NotDel%                                               
        WHERE P25.%NotDel%
        AND %Exp:cProces% 
        AND %Exp:cRecFilt%
        ORDER BY P25.P25_NUMDOC, P25.P25_CGC, P25.R_E_C_N_O_

    EndSQL

    (cAliasCab)->(DbGoTop())

	While (cAliasCab)->(!EOF())

        aHeadSF1  := {} 
        aDataIte  := {}
        aColsSD1  := {}
        aInfProd  := {}
        cLogRet   := ""
        cProdcad  := ""
        cChassi   := ""
        cLogPrd   := ""
        lcontinua := .T.
        _Fornece  := ""                                     // Edson Bella - 06/11/2026 - evita usar fornecedor do documento anterior
        _Loja     := ""                                     // Edson Bella - 06/11/2026

        _cFilDoc := (cAliasCab)->P25_CGCCAO

        fChangeFil(_cFilDoc)//Retorna a empresa e filial CAOA do documento que esta sendo processado
        
        _cTipoNf := fGetTipoNf((cAliasCab)->P25_NUMDOC,(cAliasCab)->P25_SERIE)

        If _cTipoNf == "N"

            //Busca o fornecedor pelo cnpj - Brasil
            SA2->( DBSetOrder(3) )
            If SA2->( DBSeek( xFilial("SA2") + (cAliasCab)->P25_CGC))

                _Fornece := SA2->A2_COD
                _Loja    := SA2->A2_LOJA

            else //tenta busca fornecedor estrangeiro

                IF fGetFornEx((cAliasCab)->P25_CGC)

                    _Fornece := cFornEx
                    _Loja    := cLojaEx

                Else    
                    cLogRet   += "- Fornecedor ID: "+(cAliasCab)->P25_CGC+" não foi localizado no Protheus."+" / "
                    lcontinua := .F.
                endif

            Endif
        
        elseif _cTipoNf == "D" //Devolucao

            //Busca o cliente pelo cnpj - Brasil
            SA1->( DBSetOrder(3) )
            If SA1->( DBSeek( xFilial("SA1") + (cAliasCab)->P25_CGC))

                _Fornece := SA1->A1_COD
                _Loja    := SA1->A1_LOJA

            Endif
        endif

        _cDocP25 := (cAliasCab)->P25_NUMDOC

        // Edson Bella - 05/11/2026 - Cancelamento: formulario proprio = S e cancelada = S
        lCancela := Upper(AllTrim((cAliasCab)->P25_FORMUL)) == "S" .And. Upper(AllTrim((cAliasCab)->P25_CANC)) == "S"
        cDtCanc  := AllTrim((cAliasCab)->P25_DATA)
        nRecP25  := (cAliasCab)->RECP25

        aAdd(aHeadSF1,{"F1_TIPO"    ,_cTipoNf                                      })
        aAdd(aHeadSF1,{"F1_FORMUL"  ,"N"                                           })
        aAdd(aHeadSF1,{"F1_DOC"     ,PadL(Alltrim((cAliasCab)->P25_NUMDOC), 9, '0')})
        aAdd(aHeadSF1,{"F1_SERIE"   ,(cAliasCab)->P25_SERIE                        })
        aAdd(aHeadSF1,{"F1_EMISSAO" ,dDatabase                                     })
        aAdd(aHeadSF1,{"F1_FORNECE" ,_Fornece                                      })
        aAdd(aHeadSF1,{"F1_LOJA"    ,_Loja                                         })
        aAdd(aHeadSF1,{"F1_ESPECIE" ,"CF"                                          })
        aAdd(aHeadSF1,{"F1_CHVNFE"  ,(cAliasCab)->P25_CHVNFE                       })
        
        aAdd(aHeadSF1,{"F1_DESCONT" ,(cAliasCab)->P25_DESCON })
        aAdd(aHeadSF1,{"F1_FRETE"   ,(cAliasCab)->P25_FRETE  })
        aAdd(aHeadSF1,{"F1_DESPESA" ,(cAliasCab)->P25_DESPES }) 
        aAdd(aHeadSF1,{"F1_SEGURO"  ,(cAliasCab)->P25_SEGURO })                        
    
        //BASE - IPI / ICMS / PIS COF / ICMS ST  
        aAdd(aHeadSF1,{"F1_BASIMP5", (cAliasCab)->P25_BASPIS })
        aAdd(aHeadSF1,{"F1_BASIMP6", (cAliasCab)->P25_BASCOF }) 
        aAdd(aHeadSF1,{"F1_BASEIPI", (cAliasCab)->P25_BASIPI })    
        aAdd(aHeadSF1,{"F1_BASEICM", (cAliasCab)->P25_BASICM })   
        aAdd(aHeadSF1,{"F1_BRICMS" , (cAliasCab)->P25_BASIST })   
                   
        //VALOR - IPI / ICM / PIS COF / ICMS ST
        aAdd(aHeadSF1,{"F1_VALIMP5", (cAliasCab)->P25_VLRPIS })
        aAdd(aHeadSF1,{"F1_VALIMP6", (cAliasCab)->P25_VLRCOF }) 
        aAdd(aHeadSF1,{"F1_VALIPI" , (cAliasCab)->P25_VALIPI })
        aAdd(aHeadSF1,{"F1_VALICM" , (cAliasCab)->P25_VLRICM })                               
        aAdd(aHeadSF1,{"F1_ICMSRET", (cAliasCab)->P25_VLRIST })

        _dtDigit := (cAliasCab)->P25_DTDIGI
        _dtEmiss := (cAliasCab)->P25_DTEMIS
        //_cEspeci := fGetEspec((cAliasCab)->P25_CHVNFE)   // Joni - 25/11/2026 - Chamado 001006 - Substituido pelas linhas abaixo
        _cEspeci := fGetEspec((cAliasCab)->P25_CHVNFE, (cAliasCab)->P25_ESPECI, @cMsgEsp)
        cLogPrd  += cMsgEsp + CRLF

        /* BUSCA OS ITENS DO DOCUMENTO E MONTA O ARRAY PARA INCLUSAO */

        BeginSQL alias cAliasIt

        SELECT * 
        FROM %Table:P26% P26
                
        WHERE P26.P26_NUMDOC = %exp:(cAliasCab)->P25_NUMDOC%
        AND P26.P26_SERIE = %exp:(cAliasCab)->P25_SERIE%
        AND P26.P26_CGC = %exp:(cAliasCab)->P25_CGC%
        AND P26.%NotDel%
        AND P26.R_E_C_N_O_ IN ( SELECT MAX(P26B.R_E_C_N_O_)
                                FROM %Table:P26% P26B
                                WHERE P26B.P26_NUMDOC = P26.P26_NUMDOC
                                AND P26B.P26_SERIE = P26.P26_SERIE
                                AND P26B.P26_CGC = P26.P26_CGC
                                AND P26B.P26_ITEM = P26.P26_ITEM
                                AND P26B.%NotDel% )
        ORDER BY P26.P26_ITEM

        EndSQL

        (cAliasIt)->(DbGoTop())

	    While (cAliasIt)->(!EOF())

            //INICIO - Tratativas cadastro de produto
            aInfProd := {}
            AADD(aInfProd,{{"B1_COD"    ,AllTrim((cAliasIt)->P26_CODPRO)},;
                           {"B1_CHASSI" ,Alltrim((cAliasIt)->P26_CHASSI)},;
                           {"B1_DESC"   ,AllTrim((cAliasIt)->P26_DESCRI)},;
                           {"B1_ALIQISS",        (cAliasIt)->P26_ALQISS },;
                           {"B1_CODISS" ,AllTrim((cAliasIt)->P26_CODISS)},;
                           {"B1_TIPO"   ,AllTrim((cAliasIt)->P26_TPPROD)},;
                           {"B1_UM"     ,AllTrim((cAliasIt)->P26_UM)    },;
                           {"B1_POSIPI" ,AllTrim((cAliasIt)->P26_NCM)   },;
                           {"B1_ORIGEM" ,AllTrim((cAliasIt)->P26_ORIGEM)},;
                           {"B1_LOCPAD" ,AllTrim((cAliasIt)->P26_LOCPAD)},;
                           {"B1_GRUPO"  ,AllTrim((cAliasIt)->P26_GRUPO) },;
                           {"B1_ITEMCC" ,AllTrim((cAliasIt)->P26_ITEMCT)},;
                           {"B1_LOCREC" ,AllTrim((cAliasIt)->P26_LOCREC)},;
                           {"B1_XINTEG" ,AllTrim((cAliasIt)->P26_INTERG)},;
                           {"B1_CLVL"   ,AllTrim((cAliasIt)->P26_CLVL)  },;
                           {"B1_CONTA"  ,AllTrim((cAliasIt)->P26_CONTA) }})
            
            
            nPos :=  AScan(aInfProd[1], {|x| AllTrim(x[1]) == "B1_COD"})
            If nPos > 0
                cProdcad := Padr(aInfProd[1][nPos][2] , GetSx3Cache("B1_COD","X3_TAMANHO"))
            EndIf

            nPos :=  AScan(aInfProd[1], {|x| AllTrim(x[1]) == "B1_CHASSI"})
            If nPos > 0
                cChassi := Padr(aInfProd[1][nPos][2] , GetSx3Cache("B1_CHASSI","X3_TAMANHO"))        
            EndIf

            aRetPrd  := fGetProd(aInfProd, cFilNew, cProdcad, cChassi)
            
            IF  aRetPrd[4] == 4 //!aRetPrd[1] //erro cad. produto

                //fMsgCnsle("[F01IDE02] Manutenção do cadastro de produto: "+ aRetPrd[2]) 

                //cLogPrd += aRetPrd[2] + CRLF  

                lcontinua :=.F.
            
            ElseIf aRetPrd[1] //sucesso cad. produto
            
                fMsgCnsle("[F01IDE02] Manutenção do cadastro de produto: "+ aRetPrd[2])

                cLogPrd += aRetPrd[2] + CRLF  

                lcontinua :=.T.
            Endif
            //FIM - Tratativas cadastro de produto


            //INICIO - Tratativas cadastro de TES
            cTes     := fGetTes( (cAliasIt)->P26_CFOP, (cAliasIt)->P26_CSTICM, (cAliasIt)->P26_CSTPIS, (cAliasIt)->P26_CSTCOF, (cAliasIt)->P26_CSTIPI, (cAliasIt)->P26_NATOPE )

            IF Empty(cTes)    

                fMsgCnsle("[F01IDE02] Não foi possivel determinar um TES para o produto: "+AllTrim((cAliasIt)->P26_CODPRO)+" Item: "+AllTrim((cAliasIt)->P26_ITEM)+" verifique o CFOP  demais configurações. Documento: "+AllTrim((cAliasIt)->P26_NUMDOC)+" CFOP: "+(cAliasIt)->P26_CFOP+" Filial: ")   

                cLogRet   += "- Não foi possivel determinar um TES para o produto: "+AllTrim((cAliasIt)->P26_CODPRO)+" Item: "+AllTrim((cAliasIt)->P26_ITEM)+" verifique o CFOP: "+(cAliasIt)->P26_CFOP+" / "+ CRLF
                lcontinua :=.F.
            Endif
            //FIM - Tratativas cadastro de TES

            aDataIte	:= {}

            aAdd(aDataIte,{"D1_TES"    , cTes                                ,Nil})          
            aAdd(aDataIte,{"D1_ITEM"   , StrZero(Val((cAliasIt)->P26_ITEM),4),Nil})
            aAdd(aDataIte,{"D1_COD"    , PadR(aRetPrd[3],TamSx3("D1_COD")[1]),Nil})
            aAdd(aDataIte,{"D1_QUANT"  , (cAliasIt)->P26_QUANT               ,Nil})
            aAdd(aDataIte,{"D1_VUNIT"  , (cAliasIt)->P26_VUNIT               ,Nil})
          //aAdd(aDataIte,{"D1_TOTAL"  , (cAliasIt)->P26_TOTAL               ,Nil})
            aAdd(aDataIte,{"D1_VALDESC", (cAliasIt)->P26_VALDES              ,Nil})
            aAdd(aDataIte,{"D1_VALFRE" , (cAliasIt)->P26_VALFRE              ,Nil})
            aAdd(aDataIte,{"D1_DESPESA", (cAliasIt)->P26_VALDPS              ,Nil})
            aAdd(aDataIte,{"D1_SEGURO" , (cAliasIt)->P26_VALSEG              ,Nil})
            aAdd(aDataIte,{"D1_NFORI"  , (cAliasIt)->P26_DOCORI              ,Nil})
            
            //ALIQUOTAS - IPI / ICM / PIS COF
            aAdd(aDataIte,{"D1_ALQIMP5", (cAliasIt)->P26_ALQPIS              ,Nil})       
            aAdd(aDataIte,{"D1_ALQIMP6", (cAliasIt)->P26_ALQCOF              ,Nil})
            aAdd(aDataIte,{"D1_IPI"    , (cAliasIt)->P26_ALQIPI              ,Nil})       
            aAdd(aDataIte,{"D1_PICM"   , (cAliasIt)->P26_ALQICM              ,Nil})

            //BASE - IPI / ICM / PIS COF / ICMS ST
            aAdd(aDataIte,{"D1_BASIMP5", (cAliasIt)->P26_BASPIS              ,Nil}) 
            aAdd(aDataIte,{"D1_BASIMP6", (cAliasIt)->P26_BASCOF              ,Nil})        
            aAdd(aDataIte,{"D1_BASEIPI", (cAliasIt)->P26_BASIPI              ,Nil}) 
            aAdd(aDataIte,{"D1_BASEICM", (cAliasIt)->P26_BASICM              ,Nil}) 
            aAdd(aDataIte,{"D1_BRICMS" , (cAliasIt)->P26_BASIST              ,Nil}) 
    
            //VALOR - IPI / ICM / PIS COF / ICMS ST
            aAdd(aDataIte,{"D1_VALIMP5", (cAliasIt)->P26_VALPIS              ,Nil}) 
            aAdd(aDataIte,{"D1_VALIMP6", (cAliasIt)->P26_VALCOF              ,Nil})  
            aAdd(aDataIte,{"D1_VALIPI" , (cAliasIt)->P26_VALIPI              ,Nil})    
            aAdd(aDataIte,{"D1_VALICM" , (cAliasIt)->P26_VALICM              ,Nil})   
            aAdd(aDataIte,{"D1_ICMSRET", (cAliasIt)->P26_VALIST              ,Nil}) 

            aAdd(aColsSD1, aDataIte)
            

            (cAliasIt)->(dbSkip())
        EndDo

        (cAliasIt)->(DbCloseArea())
        
        IF Empty(aHeadSF1) .OR. Empty(aColsSD1)

            fMsgCnsle("[F01IDE02]  Ocorreu um problema ao selecionar o documento, verifique cabeçalho e itens")   
            
            cLogRet   += "- Ocorreu um problema ao selecionar o documento, verifique cabeçalho e itens"+" / " + CRLF
            lcontinua := .F.

        else

            If cEmpAnt+cFilAnt <> cEmpNew+cFilNew
                
                aRetorno := STARTJOB("U_fIntegJob",getenvserver(),.t.,aHeadSF1,aColsSD1,lcontinua,_dtDigit,_dtEmiss,_cEspeci,_cFilDoc,cEmpNew,cFilNew,_Fornece,_Loja,cLogRet,cDocOrig,_cTipoNf,_cDocP25,lCancela,cDtCanc)   // Edson Bella - 05/11/2026 - lCancela e cDtCanc

                // Edson Bella - 06/11/2026 - retorno invalido ou vazio do job
                If ValType(aRetorno) <> "A" .Or. Len(aRetorno) < 2
                    aRetorno := {.F., "- Falha na execucao do job (U_fIntegJob) - sem retorno. Verifique o console/error.log do servidor."}
                ElseIf Empty(aRetorno[2])
                    aRetorno[2] := IIf(aRetorno[1], "Processado sem mensagem de retorno.", "- Erro sem mensagem de retorno.")
                EndIf

                If lCancela                                         // Edson Bella - 05/11/2026 - atualiza somente o registro do cancelamento

                    DbSelectArea('P25')
                    P25->(DbGoTo(nRecP25))
                    RecLock('P25', .F.)
                        P25->P25_STATUS := IIf(aRetorno[1], "S", "E")
                        P25->P25_LOGIMP := cLogPrd + CRLF + CRLF + aRetorno[2]
                        If aRetorno[1]
                            P25->P25_DTIMPO := Date()
                        EndIf
                    P25->(MsUnlock())

                ElseIf aRetorno[1] //Sucesso                       // Edson Bella - 05/11/2026 - If substituido por ElseIf

                    DbSelectArea('P25')
                    P25->(DbSetOrder(1))

                    If P25->(DbSeek(FWxFilial('P25') + AvKey(_cDocP25,"P25_NUMDOC")  + AvKey(aHeadSF1[4][2],"P25_SERIE")))

                        While !P25->(EOF()) .And. FWxFilial('P25') + P25->P25_NUMDOC + P25->P25_SERIE == FWxFilial('P25') + AvKey(_cDocP25,"P25_NUMDOC")  + AvKey(aHeadSF1[4][2],"P25_SERIE")

                            RecLock('P25', .F.)
                                P25->P25_STATUS := "S"
                                P25->P25_LOGIMP := cLogPrd + CRLF + CRLF + aRetorno[2]
                                P25->P25_DTIMPO := Date()
                            P25->(MsUnlock())

                            P25->(DBSkip())
                        EndDo

                    EndIf

                    P25->(DbCloseArea())
                
                Else // Erro

                    DbSelectArea('P25')
                    P25->(DbSetOrder(1))

                    If P25->(DbSeek(FWxFilial('P25') + AvKey(_cDocP25,"P25_NUMDOC")  + AvKey(aHeadSF1[4][2],"P25_SERIE")))

                        While !P25->(EOF()) .And. FWxFilial('P25') + P25->P25_NUMDOC + P25->P25_SERIE == FWxFilial('P25') + AvKey(_cDocP25,"P25_NUMDOC")  + AvKey(aHeadSF1[4][2],"P25_SERIE")

                            RecLock('P25', .F.)
                                P25->P25_STATUS := "E"
                                P25->P25_LOGIMP := cLogPrd + CRLF + CRLF + aRetorno[2]
                            P25->(MsUnlock())

                            P25->(DBSkip())
                        EndDo

                    EndIf

                Endif

                aadd(aResut,{_cDocP25,aRetorno[2],cLogPrd/*aRetPrd[2]*/})

            Else

                aRetorno := fGrvInteg(aHeadSF1,aColsSD1,lcontinua,_dtDigit,_dtEmiss,_cEspeci,_cFilDoc,cDocOrig,_cTipoNf,_cDocP25,cLogPrd,lCancela,cDtCanc,nRecP25)   // Edson Bella - 05/11/2026

                aadd(aResut,{_cDocP25,aRetorno[2],cLogPrd/*aRetPrd[2]*/})

            Endif 

            // Edson Bella - 05/11/2026 - Cancelamento processado com sucesso: exclui o registro anterior do documento (P25/P26)
            If lCancela .And. aRetorno[1]
                fDelAnt(nRecP25, (cAliasCab)->P25_CGCCAO, (cAliasCab)->P25_NUMDOC, (cAliasCab)->P25_SERIE, (cAliasCab)->P25_CGC)
            EndIf

        EndIf

    	(cAliasCab)->(dbSkip())

	EndDo

    (cAliasCab)->(DbCloseArea())

    If Type("nRecFiltP25") == "N" .and. nRecFiltP25 > 0
        Return Nil
    EndIf

    fEnvResult(aResut,lChkObj1,ljob)//Envia log de integracao

    IF ljob
        fMsgCnsle("[F01IDE02] JOB importacao de notas DEALERNET finalizado")
    else
        FWAlertInfo("Integração de notas DEALERNET finalizado, verifique o status no monitor de integração !", "INTEGRAÇÃO FINALIZADA")
    Endif

Return Nil

/*/{Protheus.doc} fGrvInteg

Gera entrada das notas que estão pendentes nas tabelas intermediarias (P25 e P26)

@author: Gilvan
@since: 09/06/2025
@Obs: Recebe o array de notas pendentes de importacao 

*/
Static function fGrvInteg(aHeadSF1,aColsSD1,lcontinua,_dtDigit,_dtEmiss,_cEspeci,_cFilDoc,cDocOrig,_cTipoNf,_cDocP25,_cLogPrd,lCancela,cDtCanc,nRecP25)   // Edson Bella - 05/11/2026 - lCancela, cDtCanc e nRecP25

Local cFunBkp   := FunName()
Local cUpdDtDig	:= ""
Local aLogAuto  := {} 
Local nAux     
Local cBkpMv    := .T. 
Local nRet1,nRet2,nRet3,nRet4 := .T.
Local aRet      := {.T., ""}
Local cFormul   := "N"                                       // Edson Bella - 04/11/2026
Local _lcontinua := .T.                                      // Edson Bella - 09/11/2026 - lcontinua dos itens fica .F. quando o produto ja existe
Local cMsgExis   := ""                                       // Joni - 18/11/2026 - Chamado 000981

Private lMsErroAuto    := .F.
Private lAutoErrNoFile := .T.
Private lMsHelpAuto    := .T.

    SetFunName("MATA910")

    // Edson Bella - 05/11/2026 - Cancelamento (FORMUL = S e CANC = S): exclui a nota pelo MATA910
    If lCancela
        //aRet := fCancNF(aHeadSF1, aColsSD1, cDtCanc, _Fornece, _Loja, _cDocP25)   // Edson Bella - 09/11/2026 - Substituido pela linha abaixo
        aRet := fCancNF(aHeadSF1, aColsSD1, cDtCanc, _Fornece, _Loja, _cDocP25, lcontinua, cLogRet, _dtDigit, _dtEmiss, _cEspeci, _cTipoNf)   // Edson Bella - 09/11/2026

        If Empty(aRet[2])                                   // Edson Bella - 06/11/2026
            aRet[2] := IIf(aRet[1], "Cancelamento processado sem mensagem de retorno.", "- Erro no cancelamento sem mensagem de retorno.")
        EndIf

        DbSelectArea('P25')
        If nRecP25 > 0
            P25->(DbGoTo(nRecP25))
            RecLock('P25', .F.)
                P25->P25_STATUS := IIf(aRet[1], "S", "E")
                P25->P25_LOGIMP := _cLogPrd + CRLF + CRLF + aRet[2]
                If aRet[1]
                    P25->P25_DTIMPO := Date()
                EndIf
            P25->(MsUnlock())
        EndIf

        SetFunName(cFunBkp)
        Return aRet
    EndIf
    
    // Verifica se a nota fiscal ja existe no Documento de Entrada
    SF1->(DbSetOrder(1))                                     // Joni - 18/11/2026 - Chamado 000981
    If SF1->(DBSeek(xFilial("SF1") + AvKey(aHeadSF1[3][2],"F1_DOC") + AvKey(aHeadSF1[4][2],"F1_SERIE") + _Fornece + _Loja + AvKey(aHeadSF1[1][2],"F1_TIPO")))

        cLogRet  += "- A NF: "+aHeadSF1[3][2]+" Serie: "+aHeadSF1[4][2]+" ja esxiste na base"+" / " + CRLF
        _lcontinua := .F.                                    // Edson Bella - 06/11/2026

    Endif

    // Joni - 18/11/2026 - Chamado 000981 - SF1 sem o tipo, SD1 da mesma chave ou item repetido: nao inclui (evita o ORA-00001 na SD1010_UNQ)
    If _lcontinua
        cMsgExis := fJaExiste(aHeadSF1, _Fornece, _Loja, aColsSD1)
        If !Empty(cMsgExis)
            cLogRet    += cMsgExis
            _lcontinua := .F.
        EndIf
    EndIf

    // Devolve o indice
    SB1->(dbSetOrder(1))

    IF _lcontinua

        BeginTran()

        /*
        Para notas de devolucao que esta sendo integrada de outro sistema o parametro deve ser desativado para nao validar e permitir a inclusão
        https://centraldeatendimento.totvs.com/hc/pt-br/articles/360022252571-Cross-Segmentos-Totvs-Backoffice-Protheus-SIGACOM-Como-configurar-o-sistema-para-n%C3%A3o-validar-a-Nota-de-Origem-no-processo-de-Devolu%C3%A7%C3%A3o

        MV_VLDNFO - Valida se a nota fiscal original existe no sistema       
        */
        If _cTipoNf == "D"

            cBkpMv := GetMv("MV_VLDNFO")

            PutMV("MV_VLDNFO", .F.)   

        Endif
        
        MsExecAuto({|x,y,z| MATA910(x,y,z)},aHeadSF1,aColsSD1,3)

        If lMsErroAuto

            cLogRet += "- Ocorreu um erro na execução do execauto MATA910"+" / " + CRLF

            aLogAuto := GetAutoGRLog()
            
            For nAux := 1 To Len(aLogAuto)
                cLogRet += aLogAuto[nAux]+" / " + CRLF
            Next
                    
            DbSelectArea('P25')
            P25->(DbSetOrder(1))
            
            If P25->(DbSeek(FWxFilial('P25') + _cDocP25 + aHeadSF1[4][2]))
                RecLock('P25', .F.)
                    P25->P25_STATUS := "E"// Erro
                    P25->P25_LOGIMP := cLogRet
                P25->(MsUnlock())
            EndIf

            P25->(DbCloseArea())

            aRet[1] := .F.
            aRet[2] := cLogRet
                    
        Else
            //Grava log da importacao dos produtos e nota            
            cLogRet := "Documento "+_cDocP25+" importado com sucesso."

            //Este bloco atualiza os dados da nota apos a inclusão: Datas de digitacao/emissao, chave e especie.
    
            SF1->(DBSeek(xFilial("SF1") + AvKey(aHeadSF1[3][2],"F1_DOC") + AvKey(aHeadSF1[4][2],"F1_SERIE") + _Fornece + _Loja + AvKey(aHeadSF1[1][2],"F1_TIPO")))

            // Edson Bella - 04/11/2026 - Formulario proprio conforme P25_FORMUL
            cFormul := fGetFormul(_cFilDoc, _cDocP25, aHeadSF1[4][2])

            cUpdDtDig	:= " UPDATE "+RetSqlName("SF1")+CRLF
            cUpdDtDig	+= " SET F1_DTDIGIT = '" + _dtDigit + "', " + CRLF
            cUpdDtDig	+= "     F1_CHVNFE  = '" + aHeadSF1[9][2] + "', " + CRLF
            cUpdDtDig	+= "     F1_EMISSAO  = '" + _dtEmiss + "', " + CRLF
            cUpdDtDig	+= "     F1_ESPECIE = '" + _cEspeci + "', " + CRLF
            cUpdDtDig	+= "     F1_FORMUL  = '" + cFormul + "' " + CRLF          // Edson Bella - 04/11/2026

            cUpdDtDig	+= " WHERE D_E_L_E_T_	= ' ' " + CRLF
            cUpdDtDig	+= " 	AND F1_FILIAL	= " + ValToSQL(SF1->F1_FILIAL) + CRLF
            cUpdDtDig	+= " 	AND F1_DOC		= " + ValToSQL(SF1->F1_DOC) + CRLF
            cUpdDtDig	+= " 	AND F1_SERIE	= " + ValToSQL(SF1->F1_SERIE) + CRLF
            cUpdDtDig	+= " 	AND F1_FORNECE	= " + ValToSQL(SF1->F1_FORNECE) + CRLF
            cUpdDtDig	+= " 	AND F1_LOJA		= " + ValToSQL(SF1->F1_LOJA) +  CRLF
            cUpdDtDig	+= " 	AND F1_TIPO		= " + ValToSQL(SF1->F1_TIPO)
            nRet1		:= TcSqlExec(cUpdDtDig)

            cUpdDtDig	:= " UPDATE "+RetSqlName("SD1")+CRLF
            cUpdDtDig	+= " SET D1_DTDIGIT = '" + _dtDigit + "', " + CRLF
            cUpdDtDig	+= "     D1_EMISSAO  = '" + _dtEmiss + "' " + CRLF
            cUpdDtDig	+= " WHERE D_E_L_E_T_	= ' ' " + CRLF
            cUpdDtDig	+= " 	AND D1_FILIAL	= " + ValToSQL(SF1->F1_FILIAL) + CRLF
            cUpdDtDig	+= " 	AND D1_DOC		= " + ValToSQL(SF1->F1_DOC) + CRLF
            cUpdDtDig	+= " 	AND D1_SERIE	= " + ValToSQL(SF1->F1_SERIE) + CRLF
            cUpdDtDig	+= " 	AND D1_FORNECE	= " + ValToSQL(SF1->F1_FORNECE) + CRLF
            cUpdDtDig	+= " 	AND D1_LOJA		= " + ValToSQL(SF1->F1_LOJA)
            nRet2		:= TcSqlExec(cUpdDtDig)

            cUpdDtDig	:= " UPDATE "+RetSqlName("SF3")+CRLF
            cUpdDtDig	+= " SET F3_ENTRADA = '" + _dtDigit  + "' ," + CRLF
            cUpdDtDig	+= "     F3_EMISSAO  = '" + _dtEmiss + "', " + CRLF
            cUpdDtDig	+= "     F3_CHVNFE  = '" + aHeadSF1[9][2] + "', " + CRLF
            cUpdDtDig	+= "     F3_ESPECIE = '" + _cEspeci + "', " + CRLF
            cUpdDtDig	+= "     F3_FORMUL  = '" + cFormul + "' " + CRLF          // Edson Bella - 04/11/2026
            cUpdDtDig	+= " WHERE D_E_L_E_T_	= ' ' " + CRLF
            cUpdDtDig	+= " 	AND F3_FILIAL	= " + ValToSQL(SF1->F1_FILIAL) + CRLF
            cUpdDtDig	+= " 	AND F3_NFISCAL	= " + ValToSQL(SF1->F1_DOC) + CRLF
            cUpdDtDig	+= " 	AND F3_SERIE	= " + ValToSQL(SF1->F1_SERIE) + CRLF
            cUpdDtDig	+= " 	AND F3_CLIEFOR	= " + ValToSQL(SF1->F1_FORNECE) + CRLF
            cUpdDtDig	+= " 	AND F3_LOJA		= " + ValToSQL(SF1->F1_LOJA)
            nRet3		:= TcSqlExec(cUpdDtDig)

            cUpdDtDig	:= " UPDATE "+RetSqlName("SFT")+CRLF
            cUpdDtDig	+= " SET FT_ENTRADA = '" + _dtDigit + "' ," + CRLF
            cUpdDtDig	+= "     FT_EMISSAO  = '" + _dtEmiss + "', " + CRLF
            cUpdDtDig	+= "     FT_CHVNFE  = '" + aHeadSF1[9][2] + "', " + CRLF
            cUpdDtDig	+= "     FT_ESPECIE = '" + _cEspeci + "', " + CRLF
            cUpdDtDig	+= "     FT_FORMUL  = '" + cFormul + "' " + CRLF          // Edson Bella - 04/11/2026
            cUpdDtDig	+= " WHERE D_E_L_E_T_	= ' ' " + CRLF
            cUpdDtDig	+= " 	AND FT_FILIAL	= " + ValToSQL(SF1->F1_FILIAL) + CRLF
            cUpdDtDig	+= " 	AND FT_NFISCAL	= " + ValToSQL(SF1->F1_DOC) + CRLF
            cUpdDtDig	+= " 	AND FT_SERIE	= " + ValToSQL(SF1->F1_SERIE) + CRLF
            cUpdDtDig	+= " 	AND FT_CLIEFOR	= " + ValToSQL(SF1->F1_FORNECE) + CRLF
            cUpdDtDig	+= " 	AND FT_LOJA		= " + ValToSQL(SF1->F1_LOJA)
            nRet4		:= TcSqlExec(cUpdDtDig)

            DbSelectArea('P25')
            P25->(DbSetOrder(1))

            //Atualiza status
            If P25->(DbSeek(FWxFilial('P25') + _cDocP25 + aHeadSF1[4][2]))
                RecLock('P25', .F.)
                    P25->P25_STATUS := "S"// Sucesso
                    P25->P25_LOGIMP := _cLogPrd + CRLF + cLogRet
                    P25_DTIMPO      := Date()
                P25->(MsUnlock())
            EndIf

            P25->(DbCloseArea())

            aRet[1] := .T.
            aRet[2] := cLogRet

        EndIf

        EndTran()
            
    Else
        
        DbSelectArea('P25')
        P25->(DbSetOrder(1))

        If P25->(DbSeek(FWxFilial('P25') + _cDocP25 + aHeadSF1[4][2]))
            RecLock('P25', .F.)
                P25->P25_STATUS := "E"// Erro
                P25->P25_LOGIMP := _cLogPrd + CRLF + CRLF + cLogRet
            P25->(MsUnlock())
        EndIf

        P25->(DbCloseArea())

        aRet[1] := .F.
        aRet[2] := cLogRet

    Endif

    //Restaura o paramtro
    PutMV("MV_VLDNFO", cBkpMv) 
           
    SetFunName(cFunBkp)

Return aRet

/*/{Protheus.doc} fGetFornEx

Busca fornecedor Extrangeiro

@author: Gilvan
@since: 09/06/2025
@Obs: 

*/

Static Function fGetFornEx(_IdForn)

Local lretEx   := .F.
Local cAliasEx := GetNextAlias()

    BeginSQL alias cAliasEx

        SELECT A2.A2_COD COD,
               A2.A2_LOJA LOJA
        FROM %Table:SA2% A2
        WHERE A2.A2_NIFEX = %Exp:_IdForn%
        AND A2.%NotDel%
        FETCH FIRST 1 ROWS ONLY

    EndSQL

    (cAliasEx)->(DbGoTop())

	IF (cAliasEx)->(!EOF())

        cFornEx := (cAliasEx)->COD
        cLojaEx := (cAliasEx)->LOJA
        lretEx  := .T.

    Endif

    (cAliasEx)->(DbCloseArea())

Return lretEx

/*/{Protheus.doc} fGetProd

Realiza manutenção no cadastro de produto

@author: Gilvan
@since: 09/06/2025
@Obs: Se econtrar o produto atualiza os dados, senao inclui.
*/
Static Function fGetProd(aInfProd, cFilNew, cProdcad, cChassi)

Local cAliasPrd := GetNextAlias()

    BeginSQL alias cAliasPrd
    
    SELECT SB1.B1_COD CODPROD  
    FROM %Table:SB1% SB1       
    WHERE SB1.%NotDel%   
      AND SB1.B1_FILIAL  = %xfilial:SB1%
      AND SB1.B1_COD     = %Exp:cProdcad%

    UNION ALL

    SELECT SB1.B1_COD CODPROD
    FROM %Table:SB1% SB1      
    WHERE SB1.%NotDel% 
      AND SB1.B1_FILIAL  = %xfilial:SB1%       
      AND SB1.B1_XDEALER = %Exp:cProdcad%

    UNION ALL

    SELECT SB1.B1_COD CODPROD    
    FROM %Table:SB1% SB1      
    WHERE SB1.%NotDel%  
      AND SB1.B1_FILIAL  = %xfilial:SB1%      
      AND SB1.B1_CHASSI  = %Exp:cChassi%

    FETCH FIRST 1 ROWS ONLY        

    EndSQL

    (cAliasPrd)->(DbGoTop())

	IF (cAliasPrd)->(!EOF()) //Se encontrou atualiza

        aRetPrd := fIncProd((cAliasPrd)->CODPROD, aInfProd, 4)

    Else //Se nao encontrou inclui
        
        aRetPrd := fIncProd((cAliasPrd)->CODPROD,aInfProd, 3)

    Endif          

    (cAliasPrd)->(DbCloseArea())

Return aRetPrd

/*/{Protheus.doc} fGetTes

Determina TES de acordo com o CFOP

@author: Gilvan
@since: 09/06/2025
@Obs: Os impostos são incluidos via execauto ja calculados 
      porem é obrigatorio informar o TES no array de itens

*/

Static Function fGetTes(_cfop, _cCstIcm, _cCstPis, _cCstCof, _cCstIpi, _NatOpe )

Local cRetTes   := ""
Local cAliasTs  := GetNextAlias()

    //Busca o TES ideal de acordo com os impostos do produto
    BeginSQL alias cAliasTs

    SELECT P27.P27_TES CODTES
    FROM %Table:P27% P27          
        
    WHERE P27.%NotDel% 
    AND   P27.P27_FILIAL = %Exp:cFilNew%        
    AND   P27.P27_CFOP   = %Exp:_cfop%        //F4_CF
    AND   P27.P27_CST    = %Exp:_cCstIcm%     //F4_SITTRIB
    AND   P27.P27_CSTPIS = %Exp:_cCstPis%     //F4_CSTCOF
    AND   P27.P27_CSTCOF = %Exp:_cCstCof%     //F4_CSTPIS
    AND   P27.P27_CSTIPI = %Exp:_cCstIpi%     //F4_CTIPI
    //AND   P27.P27_NATOPE LIKE %Exp:_NatOpe% 

    FETCH FIRST 1 ROWS ONLY 

    EndSQL

    (cAliasTs)->(DbGoTop())

	IF (cAliasTs)->(!EOF())

        cRetTes := (cAliasTs)->CODTES

    Endif 

    (cAliasTs)->(DbCloseArea())

Return cRetTes

/*/{Protheus.doc} fChangeFil

Retorna a empresa/filial da CAOA de acordo com o cnpj informado no arquivo

@author: Gilvan
@since: 09/06/2025
@Obs: 

*/
Static Function fChangeFil(cFilCgc,lvolta)

Local   aArea   := FWGetArea()
Local cAliasEmp := GetNextAlias()

Default lVolta  := .F.
  
    BeginSQL alias cAliasEmp

        SELECT SM0.M0_CODIGO CODEMP,
            SM0.M0_CODFIL CODFIL
        FROM SYS_COMPANY SM0        
        WHERE SM0.%NotDel%
        AND   SM0.M0_CGC = %Exp:cFilCgc%
        FETCH FIRST 1 ROWS ONLY 

        EndSQL

        (cAliasEmp)->(DbGoTop())

        IF (cAliasEmp)->(!EOF())
            cEmpNew := Alltrim((cAliasEmp)->CODEMP)
            cFilNew := Alltrim((cAliasEmp)->CODFIL)
        Endif

        (cAliasEmp)->(DbCloseArea())

    FWRestArea(aArea)

Return

/*/{Protheus.doc} fRetEmp

Busca a empresa e filial da CAOA de acordo com o cnpj informado no arquivo

@author: Gilvan
@since: 09/06/2025
@Obs: 
*/

Static function fRetEmp(cFilCgc)

Local cAliasEmp := GetNextAlias()

    BeginSQL alias cAliasEmp

    SELECT SM0.M0_CODIGO CODEMP,
           SM0.M0_CODFIL CODFIL
    FROM SYS_COMPANY SM0        
    WHERE SM0.%NotDel%
    AND   SM0.M0_CGC = %Exp:cFilCgc%
    FETCH FIRST 1 ROWS ONLY 

    EndSQL

    (cAliasEmp)->(DbGoTop())

	IF (cAliasEmp)->(!EOF())
        cEmpNew := Alltrim((cAliasEmp)->CODEMP)
        cFilNew := Alltrim((cAliasEmp)->CODFIL)
    Endif

    (cAliasEmp)->(DbCloseArea())

Return nil

/*/{Protheus.doc} fGetTipoNf

Retorna o tipo da nota N=Normal D=Devolucao

@author: Gilvan
@since: 07/07/2025
@Obs: Verifico somente o primeiro CFOP da nota, pois uma mesma nota NÃO pode conter dois tipos de cfop
*/
Static Function fGetTipoNf(_Doc,_Serie) 

Local cRetTipo := ""
Local cDevCfop := SuperGetMv( "MV_DEVCFOP", .F., '6949/6913/5913/5949/1949/2949/5206/6206/1902/5902/6902/1909/2913/6914/2914/1913/1914/1410/2410/3949/7949/1411', )

    DbSelectArea('P26')
    P25->(DbSetOrder(1))   
    If P26->(DbSeek(FWxFilial('P26') + AvKey(_Doc,"P26_NUMDOC") + AvKey(_Serie,"P26_SERIE")))

        If P26->P26_CFOP $ cDevCfop

            cRetTipo := "D" //Devolucao

        else

            cRetTipo := "N" //Normal

        EndIf
    Endif 

    P26->(DbCloseArea())

Return cRetTipo

/*/{Protheus.doc} fGetEspec

Retorna a especie para nota de entrada de acordo com o modelo da chave

@author: Gilvan
@since: 07/08/2025
@Obs:
@history 25/11/2026, Joni (TOTVS), Chamado 001006: especie pelo cadastro (tabela 42 do SX5) conforme o modelo da
         chave (posicoes 21 e 22) e a funcao padrao AModNot. Parametros _cEspArq (especie enviada pelo DealerNet,
         P25_ESPECI) e cMsgEsp (por referencia: especie gravada e motivo, vai para o log da P25).
*/
Static Function fGetEspec(_ChvNfe, _cEspArq, cMsgEsp)

Local _RetSpec := ""
Local cChvOri  := AllTrim(IIf(ValType(_ChvNfe) == "C", _ChvNfe, ""))
Local cChave   := ""
Local cModelo  := ""
Local cEspArq  := ""
Local aEspec   := {}
Local nI       := 0

Default _cEspArq := ""

    // Joni - 25/11/2026 - Chamado 001006 - CASE fixo substituido pelo cadastro de especies (tabela 42 do SX5)
    //IF !Empty(_ChvNfe )
    //    DO CASE
    //        CASE SubStr(_ChvNfe,21,2) == "55"
    //            _RetSpec := "SPED"
    //        CASE SubStr(_ChvNfe,21,2) == "65"
    //            _RetSpec := "NFSE"
    //        CASE SubStr(_ChvNfe,21,2) == "57"
    //            _RetSpec := "CTE"
    //        OTHERWISE
    //            _RetSpec := "NFE"
    //    ENDCASE
    //Else
    //    _RetSpec := "NFE"
    //Endif

    cMsgEsp := ""
    cEspArq := Upper(AllTrim(StrTran(StrTran(IIf(ValType(_cEspArq) == "C", _cEspArq, ""), "'", ""), '"', "")))
    aEspec  := FWGetSX5("42")   // {filial, tabela, chave, descricao}

    // So os digitos da chave (o arquivo pode trazer espaco ou aspas)
    For nI := 1 To Len(cChvOri)
        If IsDigit(SubStr(cChvOri, nI, 1))
            cChave += SubStr(cChvOri, nI, 1)
        EndIf
    Next nI

    If Len(cChave) == 44

        cModelo := SubStr(cChave, 21, 2)

        // A especie enviada pelo DealerNet vale quando e do mesmo modelo da chave; senao, a especie do cadastro com esse modelo
        If !Empty(cEspArq) .And. aScan(aEspec, {|x| AllTrim(x[3]) == cEspArq}) > 0 .And. AModNot(cEspArq) == cModelo
            _RetSpec := cEspArq
        Else
            For nI := 1 To Len(aEspec)
                If AModNot(AllTrim(aEspec[nI][3])) == cModelo
                    _RetSpec := AllTrim(aEspec[nI][3])
                    Exit
                EndIf
            Next nI
        EndIf

        If !Empty(_RetSpec)
            cMsgEsp := "- Especie " + _RetSpec + " pelo modelo " + cModelo + " da chave de acesso."
        Else
            cMsgEsp := "- Modelo " + cModelo + " da chave de acesso sem especie no cadastro (tabela 42)"
        EndIf

    ElseIf Empty(cChvOri) .Or. Empty(cChave)
        cMsgEsp := "- Documento sem chave de acesso"
    Else
        cMsgEsp := "- Chave de acesso [" + cChvOri + "] invalida (o modelo fica nas posicoes 21 e 22 da chave de 44 digitos)"
    EndIf

    // Sem modelo: especie enviada pelo DealerNet se existir no cadastro, senao NFE (como antes)
    If Empty(_RetSpec)
        If !Empty(cEspArq) .And. aScan(aEspec, {|x| AllTrim(x[3]) == cEspArq}) > 0
            _RetSpec := cEspArq
        Else
            _RetSpec := "NFE"
        EndIf
        cMsgEsp += ": especie " + _RetSpec + "."
    EndIf

Return _RetSpec

/*/{Protheus.doc} fIntegJob

Integra uma nota de entrada via startjob caso seja necessario trocar empresa/filial em tempo de execução

Esta funcao se torna necesaria ja que a Totvs passou a proibir a manipulação das variaveis cEmpAnt e cfilAnt em tempo de execução
desta maneira temos que abrir uma nova thread e preparar um novo ambiente com a nova empresa/filial que desejamos incluir os registros

@author: Gilvan
@since: 07/08/2025
@Obs: 
*/
User Function fIntegJob(aHeadSF1,aColsSD1,lcontinua,_dtDigit,_dtEmiss,_cEspeci,_cFilDoc,_cEmpNew,_cFilNew,_Fornece,_Loja,cLogRet,cDocOrig,_cTipoNf,_cDocP25,lCancela,cDtCanc)   // Edson Bella - 05/11/2026 - lCancela e cDtCanc

Local cFunBkp                 := FunName()
Local cUpdDtDig               := ""
Local aLogAuto                := {} 
Local nAux      
Local cBkpMv                  := .T.
Local nRet1,nRet2,nRet3,nRet4 := .T.
//Local aTables                 := {"SF1","SD1","SF3","SFT","CD2","P25","P26","P27"}
Local aRet                    := {.T., ""}
Local cFormul                 := "N"                         // Edson Bella - 04/11/2026
Local _lcontinua              := .T.                         // Edson Bella - 09/11/2026 - lcontinua dos itens fica .F. quando o produto ja existe
Local cMsgExis                := ""                          // Joni - 18/11/2026 - Chamado 000981

Private lMsErroAuto    := .F.
Private lAutoErrNoFile := .T.
Private lMsHelpAuto    := .T.

    //PREPARE ENVIRONMENT EMPRESA _cEmpNew FILIAL _cFilNew MODULO "COM"
    RpcClearEnv()
    //RpcSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963
	RPCSetEnv(_cEmpNew, _cFilNew,,,"COM") //,"U_fIntegJob",aTables)

    SetFunName("MATA910")

    // Edson Bella - 05/11/2026 - Cancelamento (FORMUL = S e CANC = S): exclui a nota pelo MATA910
    If lCancela
        //aRet := fCancNF(aHeadSF1, aColsSD1, cDtCanc, _Fornece, _Loja, _cDocP25)   // Edson Bella - 09/11/2026 - Substituido pela linha abaixo
        aRet := fCancNF(aHeadSF1, aColsSD1, cDtCanc, _Fornece, _Loja, _cDocP25, lcontinua, cLogRet, _dtDigit, _dtEmiss, _cEspeci, _cTipoNf)   // Edson Bella - 09/11/2026
        SetFunName(cFunBkp)
        RPCClearEnv()
        Return aRet
    EndIf
    
    // Verifica se a nota fiscal ja existe no Documento de Entrada
    SF1->(DbSetOrder(1))                                     // Joni - 18/11/2026 - Chamado 000981
    If SF1->(DBSeek(xFilial("SF1") + AvKey(aHeadSF1[3][2],"F1_DOC") + AvKey(aHeadSF1[4][2],"F1_SERIE") + _Fornece + _Loja + AvKey(aHeadSF1[1][2],"F1_TIPO")))

        cLogRet  += "- A NF: "+aHeadSF1[3][2]+" Serie: "+aHeadSF1[4][2]+" ja esxiste na base"+" / " + CRLF
        _lcontinua := .F.

    Endif

    // Joni - 18/11/2026 - Chamado 000981 - SF1 sem o tipo, SD1 da mesma chave ou item repetido: nao inclui (evita o ORA-00001 na SD1010_UNQ)
    If _lcontinua
        cMsgExis := fJaExiste(aHeadSF1, _Fornece, _Loja, aColsSD1)
        If !Empty(cMsgExis)
            cLogRet    += cMsgExis
            _lcontinua := .F.
        EndIf
    EndIf

    // Devolve o indice
    SB1->(dbSetOrder(1))

    IF _lcontinua                                            // Edson Bella - 06/11/2026

        BeginTran()

        /*
        Para nota de devolucao que esta sendo integrada de outro sistema o parametro deve ser desativado para nao validar e permitir a inclusão
        https://centraldeatendimento.totvs.com/hc/pt-br/articles/360022252571-Cross-Segmentos-Totvs-Backoffice-Protheus-SIGACOM-Como-configurar-o-sistema-para-n%C3%A3o-validar-a-Nota-de-Origem-no-processo-de-Devolu%C3%A7%C3%A3o

        MV_VLDNFO - Valida se a nota fiscal original existe no sistema       
        */
        If _cTipoNf == "D"

            cBkpMv := GetMv("MV_VLDNFO")

            PutMV("MV_VLDNFO", .F.)   

        Endif

        MsExecAuto({|x,y,z| MATA910(x,y,z)},aHeadSF1,aColsSD1,3)

        If lMsErroAuto

            cLogRet += "- Ocorreu um erro na execução do execauto MATA910"+" / " + CRLF

            aLogAuto := GetAutoGRLog()
            
            For nAux := 1 To Len(aLogAuto)
                cLogRet += aLogAuto[nAux]+" / " 
            Next

            aRet[1] := .F.
            aRet[2] := cLogRet
                    
        Else
            //Este bloco atualiza os dados da nota apos a inclusão: Datas de digitacao/emissao, chave e especie.
            SF1->(DBSeek(xFilial("SF1") + AvKey(aHeadSF1[3][2],"F1_DOC") + AvKey(aHeadSF1[4][2],"F1_SERIE") + _Fornece + _Loja + AvKey(aHeadSF1[1][2],"F1_TIPO")))

            // Edson Bella - 04/11/2026 - Formulario proprio conforme P25_FORMUL
            cFormul := fGetFormul(_cFilDoc, _cDocP25, aHeadSF1[4][2])

            cUpdDtDig	:= " UPDATE "+RetSqlName("SF1")+CRLF
            cUpdDtDig	+= " SET F1_DTDIGIT = '" + _dtDigit + "', " + CRLF
            cUpdDtDig	+= "     F1_CHVNFE  = '" + aHeadSF1[9][2] + "', " + CRLF
            cUpdDtDig	+= "     F1_EMISSAO  = '" + _dtEmiss + "', " + CRLF
            cUpdDtDig	+= "     F1_ESPECIE = '" + _cEspeci + "', " + CRLF
            cUpdDtDig	+= "     F1_FORMUL  = '" + cFormul + "' " + CRLF          // Edson Bella - 04/11/2026

            cUpdDtDig	+= " WHERE D_E_L_E_T_	= ' ' " + CRLF
            cUpdDtDig	+= " 	AND F1_FILIAL	= " + ValToSQL(SF1->F1_FILIAL) + CRLF
            cUpdDtDig	+= " 	AND F1_DOC		= " + ValToSQL(SF1->F1_DOC) + CRLF
            cUpdDtDig	+= " 	AND F1_SERIE	= " + ValToSQL(SF1->F1_SERIE) + CRLF
            cUpdDtDig	+= " 	AND F1_FORNECE	= " + ValToSQL(SF1->F1_FORNECE) + CRLF
            cUpdDtDig	+= " 	AND F1_LOJA		= " + ValToSQL(SF1->F1_LOJA) +  CRLF
            cUpdDtDig	+= " 	AND F1_TIPO		= " + ValToSQL(SF1->F1_TIPO)
            nRet1		:= TcSqlExec(cUpdDtDig)

            cUpdDtDig	:= " UPDATE "+RetSqlName("SD1")+CRLF
            cUpdDtDig	+= " SET D1_DTDIGIT = '" + _dtDigit + "', " + CRLF
            cUpdDtDig	+= "     D1_EMISSAO  = '" + _dtEmiss + "' " + CRLF
            cUpdDtDig	+= " WHERE D_E_L_E_T_	= ' ' " + CRLF
            cUpdDtDig	+= " 	AND D1_FILIAL	= " + ValToSQL(SF1->F1_FILIAL) + CRLF
            cUpdDtDig	+= " 	AND D1_DOC		= " + ValToSQL(SF1->F1_DOC) + CRLF
            cUpdDtDig	+= " 	AND D1_SERIE	= " + ValToSQL(SF1->F1_SERIE) + CRLF
            cUpdDtDig	+= " 	AND D1_FORNECE	= " + ValToSQL(SF1->F1_FORNECE) + CRLF
            cUpdDtDig	+= " 	AND D1_LOJA		= " + ValToSQL(SF1->F1_LOJA)
            nRet2		:= TcSqlExec(cUpdDtDig)

            cUpdDtDig	:= " UPDATE "+RetSqlName("SF3")+CRLF
            cUpdDtDig	+= " SET F3_ENTRADA = '" + _dtDigit  + "' ," + CRLF
            cUpdDtDig	+= "     F3_EMISSAO  = '" + _dtEmiss + "', " + CRLF
            cUpdDtDig	+= "     F3_CHVNFE  = '" + aHeadSF1[9][2] + "', " + CRLF
            cUpdDtDig	+= "     F3_ESPECIE = '" + _cEspeci + "', " + CRLF
            cUpdDtDig	+= "     F3_FORMUL  = '" + cFormul + "' " + CRLF          // Edson Bella - 04/11/2026
            cUpdDtDig	+= " WHERE D_E_L_E_T_	= ' ' " + CRLF
            cUpdDtDig	+= " 	AND F3_FILIAL	= " + ValToSQL(SF1->F1_FILIAL) + CRLF
            cUpdDtDig	+= " 	AND F3_NFISCAL	= " + ValToSQL(SF1->F1_DOC) + CRLF
            cUpdDtDig	+= " 	AND F3_SERIE	= " + ValToSQL(SF1->F1_SERIE) + CRLF
            cUpdDtDig	+= " 	AND F3_CLIEFOR	= " + ValToSQL(SF1->F1_FORNECE) + CRLF
            cUpdDtDig	+= " 	AND F3_LOJA		= " + ValToSQL(SF1->F1_LOJA)
            nRet3		:= TcSqlExec(cUpdDtDig)

            cUpdDtDig	:= " UPDATE "+RetSqlName("SFT")+CRLF
            cUpdDtDig	+= " SET FT_ENTRADA = '" + _dtDigit + "' ," + CRLF
            cUpdDtDig	+= "     FT_EMISSAO  = '" + _dtEmiss + "', " + CRLF
            cUpdDtDig	+= "     FT_CHVNFE  = '" + aHeadSF1[9][2] + "', " + CRLF
            cUpdDtDig	+= "     FT_ESPECIE = '" + _cEspeci + "', " + CRLF
            cUpdDtDig	+= "     FT_FORMUL  = '" + cFormul + "' " + CRLF          // Edson Bella - 04/11/2026
            cUpdDtDig	+= " WHERE D_E_L_E_T_	= ' ' " + CRLF
            cUpdDtDig	+= " 	AND FT_FILIAL	= " + ValToSQL(SF1->F1_FILIAL) + CRLF
            cUpdDtDig	+= " 	AND FT_NFISCAL	= " + ValToSQL(SF1->F1_DOC) + CRLF
            cUpdDtDig	+= " 	AND FT_SERIE	= " + ValToSQL(SF1->F1_SERIE) + CRLF
            cUpdDtDig	+= " 	AND FT_CLIEFOR	= " + ValToSQL(SF1->F1_FORNECE) + CRLF
            cUpdDtDig	+= " 	AND FT_LOJA		= " + ValToSQL(SF1->F1_LOJA)
            nRet4		:= TcSqlExec(cUpdDtDig)
            
            aRet[1] := .T.
            aRet[2] := "Documento importado com sucesso !!"

        EndIf

        EndTran()
            
    Else
        aRet[1] := .F.
        aRet[2] := cLogRet
    Endif

    //Restaura o paramtro
    PutMV("MV_VLDNFO", cBkpMv) 
           
    SetFunName(cFunBkp)

    //RESET ENVIRONMENT
    RPCClearEnv()
    
Return aRet

/*/{Protheus.doc} fMsgCnsle

    Imprime mensagem no Console.log

	@author Luiz Junior
	@since 20/11/2025
*/
Static function fMsgCnsle( ctxt as character )
   Default ctxt := ""

   Conout(ctxt)

Return(nil)

/*/{Protheus.doc} fEnvResult

Envia Resultado da integracao por email

@author: Gilvan
@since: 08/10/2025
@Obs: 
*/
Static Function fEnvResult(aResut,lChkObj1,ljob)

    Local _cRot    := "F01IDE02"
    Local y        
    Local x
    Local nHandle 
    Local cLogTxt  := ""
    Local cPasta   := ""
    Local cArquivo := ""
    Local cDirLog  := SuperGetMv( "MV_LOGDEA", .F., 'DEALERNET/LOG/', )
    Local cRecMail := SuperGetMv( "MV_MAILDEA", .F., "", ) 
    Local cHtml    := ""
    Local cObs     := ""

    If !ljob .and. lChkObj1 //Envia log por email

        cHtml +=" <HTML>

        For x := 1 To len(aResut)

            cHtml +=" <table border='1'>         
            cHtml +="   <tr>                                 
            cHtml +="	    <th>Documento</th>                  
            cHtml +="	    <td colspan='2'>"+aResut[x][1]+"</td> 
            cHtml +="	</tr>                                
            cHtml +="   <tr>                              
            cHtml +="	    <th>Log importação</th>           
            cHtml +="		<td colspan='2'>"+aResut[x][2]+"</td> 
            cHtml +="	</tr>  
            cHtml +="   <tr>                              
            cHtml +="	    <th>Log Produtos</th>           
            cHtml +="		<td colspan='2'>"+aResut[x][3]+"</td> 
            cHtml +="	</tr>  
            cHtml +="</table> 
            cHtml +="</br>

        Next

        U_ZGENMAIL(cRecMail,,"Log de Integração DEALERNET",cHtml,,.F.,.T.,_cRot,cObs,) 

    Endif

    If ljob //Se via job gera o log no diretorio

        For y := 1 To len(aResut)  
                cLogTxt += "Documento: "+aResut[y][1] +" - "+aResut[y][2] +" - Cadastro do produto: "+aResut[y][3] + CRLF
        Next
            
        cPasta   := GetSrvProfString("StartPath","")+cDirLog
        cArquivo := "log_integracao_dealernet.txt"

        //Cria o arquivo de logs
        nHandle := FCREATE(cPasta + cArquivo)
        fclose(nHandle)
            
        if nHandle = -1
            fMsgCnsle("Erro ao criar arquivo - ferror " + Str(Ferror()))
        else
            nHandle := fopen(cPasta + cArquivo , FO_READWRITE + FO_SHARED )
            If nHandle == -1
                fMsgCnsle('Erro de abertura : FERROR '+str(ferror(),4))
            Else
                FSeek(nHandle, 0, FS_END)         // Posiciona no fim do arquivo
                FWrite(nHandle, cLogTxt, F_BLOCK) // Insere texto no arquivo
                fclose(nHandle)                   // Fecha arquivo
            Endif
        Endif    
    Endif

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} xPrcP25
Reprocessa um registro P25 (status P ou E) reusando fGetPend.

@type function
@author Pedro Oliveira
@since 01/09/2026
@version 1.0.0
@param nRecP25, numeric, RecNo da P25
@return array, {lOk, cMsg}
/*/
//-------------------------------------------------------------------
User Function xPrcP25(nRecP25)

Local aArea := FWGetArea()
Local aRet  := {.F., ""}
Local cStatus := ""

Default nRecP25 := 0

    If nRecP25 <= 0
        Return {.F., "RecNo invalido."}
    EndIf

    DbSelectArea("P25")
    P25->(DbGoTo(nRecP25))

    If P25->(Eof()) .or. P25->(RecNo()) <> nRecP25
        FWRestArea(aArea)
        Return {.F., "Registro P25 nao localizado."}
    EndIf

    cStatus := AllTrim(P25->P25_STATUS)

    If cStatus == "S"
        FWRestArea(aArea)
        Return {.F., "Nota ja integrada."}
    EndIf

    If !(cStatus $ "P|E")
        FWRestArea(aArea)
        Return {.F., "Status nao permitido para reprocessar."}
    EndIf

    Private ljob := .T.
    Private aHeadSF1 := {}
    Private aDataIte := {}
    Private aColsSD1 := {}
    Private lcontinua := .T.
    Private cDevCfop := ""
    Private cFornEx := ""
    Private cLojaEx := ""
    Private cLogRet := ""
    Private _Fornece := ""
    Private _Loja := ""
    Private _cEspeci := ""
    Private cEmpNew := ""
    Private cFilNew := ""
    Private _dtDigit
    Private _dtEmiss
    Private lChkObj1 := .T.
    Private lChkObj2 := .F.
    Private nRecFiltP25 := nRecP25

    fGetPend()

    DbSelectArea("P25")
    P25->(DbGoTo(nRecP25))

    If AllTrim(P25->P25_STATUS) == "S"
        aRet := {.T., AllTrim(P25->P25_LOGIMP)}
    Else
        aRet := {.F., IIf(Empty(P25->P25_LOGIMP), "Falha no reprocessamento.", AllTrim(P25->P25_LOGIMP))}
    EndIf

    FWRestArea(aArea)

Return aRet

/*/{Protheus.doc} fIncProd

Manutenção no cadastro de produto

@author: Gilvan
@since: 21/09/2026
@Obs: 
*/
Static Function fIncProd(cExistPrd, aInfProd,nOpc)

    Local aRetProd  := {}
    Local aErro     := {}
    Local lOk       := .F.
    Local cProdcad  := ""
    Local cChassi   := ""
    Local cDescPrd  := ""
    Local nAlqIss   := 0
    Local cCodIss   := ""
    Local cTipo     := ""
    Local cUm       := ""
    Local cNcm      := ""
    Local cOrig     := ""
    Local cLocPad   := ""
    Local cGrupo    := ""
    Local cItemC    := ""
    Local cLocRec   := ""
    Local cXinteg   := ""
    Local cClvl     := ""
    Local cConta    := ""
    Local cRet      := ""
    Local cBkpMvPf  := GetMv("MV_VLDNFO")
    Local cOper     := IIF(nOpc == 3," Inclusao"," Alteracao")
    Local aAreaSB1  := SB1->( GetArea() )
    Local oModel    := Nil
    Local oSB1Mod   := Nil

    //Nao abrir tela para vinculo de perfil tributario
    PutMV("MV_FACAUTO ", .F.)  

    //Indice da SB1 cadastro de produtos
    SB1->( DbSetOrder(1) ) // B1_FILIAL+B1_COD

    nPos :=  AScan(aInfProd[1], {|x| AllTrim(x[1]) == "B1_COD"})
	If nPos > 0
        cProdcad := Padr(aInfProd[1][nPos][2] , GetSx3Cache("B1_XDEALER","X3_TAMANHO"))
    Endif 

    nPos :=  AScan(aInfProd[1], {|x| AllTrim(x[1]) == "B1_CHASSI"})
	If nPos > 0
        cChassi := Padr(aInfProd[1][nPos][2] , GetSx3Cache("B1_CHASSI","X3_TAMANHO"))        
    EndIf

    nPos :=  AScan(aInfProd[1], {|x| AllTrim(x[1]) == "B1_DESC"})
	If nPos > 0
        cDescPrd := Padr(aInfProd[1][nPos][2] , GetSx3Cache("B1_DESC","X3_TAMANHO"))
    EndIf

    nPos :=  AScan(aInfProd[1], {|x| AllTrim(x[1]) == "B1_ALIQISS"})
	If nPos > 0
        nAlqIss := aInfProd[1][nPos][2]         
    EndIf

    nPos :=  AScan(aInfProd[1], {|x| AllTrim(x[1]) == "B1_CODISS"})
	If nPos > 0
        cCodIss := Padr(aInfProd[1][nPos][2] , GetSx3Cache("B1_CODISS","X3_TAMANHO"))        
    EndIf

    nPos :=  AScan(aInfProd[1], {|x| AllTrim(x[1]) == "B1_TIPO"})
	If nPos > 0
        cTipo := Padr(aInfProd[1][nPos][2] , GetSx3Cache("B1_TIPO","X3_TAMANHO"))
    EndIf

    nPos :=  AScan(aInfProd[1], {|x| AllTrim(x[1]) == "B1_UM"})
	If nPos > 0
        cUm := Padr(aInfProd[1][nPos][2] , GetSx3Cache("B1_UM","X3_TAMANHO"))        
    EndIf

    nPos :=  AScan(aInfProd[1], {|x| AllTrim(x[1]) == "B1_POSIPI"})
	If nPos > 0
        cNcm := Padr(aInfProd[1][nPos][2] , GetSx3Cache("B1_POSIPI","X3_TAMANHO"))
    EndIf

    nPos :=  AScan(aInfProd[1], {|x| AllTrim(x[1]) == "B1_ORIGEM"})
	If nPos > 0
        cOrig := IIF(Padr(aInfProd[1][nPos][2] , GetSx3Cache("B1_ORIGEM","X3_TAMANHO")) == "N","0","1")
    EndIf

    nPos :=  AScan(aInfProd[1], {|x| AllTrim(x[1]) == "B1_LOCPAD"})
	If nPos > 0
        cLocPad := Padr(aInfProd[1][nPos][2] , GetSx3Cache("B1_LOCPAD","X3_TAMANHO"))
    EndIf

    nPos :=  AScan(aInfProd[1], {|x| AllTrim(x[1]) == "B1_GRUPO"})
	If nPos > 0
        cGrupo := Padr(aInfProd[1][nPos][2] , GetSx3Cache("B1_GRUPO","X3_TAMANHO"))        
    EndIf

    nPos :=  AScan(aInfProd[1], {|x| AllTrim(x[1]) == "B1_ITEMCC"})
	If nPos > 0
        cItemC := Padr(aInfProd[1][nPos][2] , GetSx3Cache("B1_ITEMCC","X3_TAMANHO"))        
    EndIf

    nPos :=  AScan(aInfProd[1], {|x| AllTrim(x[1]) == "B1_LOCREC"})
	If nPos > 0
        cLocRec := Padr(aInfProd[1][nPos][2] , GetSx3Cache("B1_LOCREC","X3_TAMANHO"))        
    EndIf

    nPos :=  AScan(aInfProd[1], {|x| AllTrim(x[1]) == "B1_XINTEG"})
	If nPos > 0
        cXinteg := Padr(aInfProd[1][nPos][2] , GetSx3Cache("B1_XINTEG","X3_TAMANHO"))        
    EndIf

    nPos :=  AScan(aInfProd[1], {|x| AllTrim(x[1]) == "B1_CLVL"})
	If nPos > 0
        cClvl := Padr(aInfProd[1][nPos][2] , GetSx3Cache("B1_CLVL","X3_TAMANHO"))        
    EndIf

    nPos :=  AScan(aInfProd[1], {|x| AllTrim(x[1]) == "B1_CONTA"})
	If nPos > 0
        cConta := Padr(aInfProd[1][nPos][2] , GetSx3Cache("B1_CONTA","X3_TAMANHO"))        
    EndIf

    //Pegando o modelo de dados, setando a operação de inclusão
    oModel := FWLoadModel("MATA010")
    oModel:SetOperation(nOpc)
    oModel:Activate()
    
    //Pegando o model e setando os campos
    oSB1Mod := oModel:GetModel("SB1MASTER")

    IF nOpc == 3 //inlcui
        oSB1Mod:SetValue("B1_COD"     , cProdcad )
    EndiF
    oSB1Mod:SetValue("B1_XDEALER" , cProdcad ) 
    oSB1Mod:SetValue("B1_CHASSI"  , cChassi  )
    oSB1Mod:SetValue("B1_DESC"    , cDescPrd ) 
    oSB1Mod:SetValue("B1_ALIQISS" , nAlqIss  )
    oSB1Mod:SetValue("B1_CODISS"  , cCodIss  )
    oSB1Mod:SetValue("B1_TIPO"    , cTipo    ) 
    oSB1Mod:SetValue("B1_UM"      , cUm      )
    oSB1Mod:SetValue("B1_POSIPI"  , cNcm     )
    oSB1Mod:SetValue("B1_ORIGEM"  , cOrig    ) 
    oSB1Mod:SetValue("B1_LOCPAD"  , cLocPad  )
    oSB1Mod:SetValue("B1_GRUPO"   , cGrupo   )
    oSB1Mod:SetValue("B1_ITEMCC"  , cItemC   )
    oSB1Mod:SetValue("B1_LOCREC"  , cLocRec  )
    oSB1Mod:SetValue("B1_XINTEG"  , cXinteg  )
    oSB1Mod:SetValue("B1_CLVL"    , cClvl    )
    oSB1Mod:SetValue("B1_CONTA"   , cConta   )
 
    //Se conseguir validar as informações
    If oModel:VldData()
        //Tenta realizar o Commit
        If oModel:CommitData()
            lOk := .T.
        Else //Se não deu certo, altera a variável para false
            lOk := .F.
        EndIf
    Else //Se não conseguir validar as informações, altera a variável para false
        lOk := .F.
    EndIf
    
    //Se não deu certo a inclusão, mostra a mensagem de erro
    If ! lOk
        //Busca o Erro do Modelo de Dados
        aErro     := oModel:GetErrorMessage()
                
        //Monta o Texto que será mostrado na tela do LOG do motorJob        
        cRet := "Id do campo de erro: "        + ' [' + cValToChar(aErro[04]) + '], ' + CRLF      
        cRet += "Mensagem do erro: "           + ' [' + cValToChar(aErro[06]) + '], ' + CRLF
        cRet += "Mensagem da solução: "        + ' [' + cValToChar(aErro[07]) + '], ' + CRLF
        
        aadd(aRetProd,.F.)
        aadd(aRetProd,cRet)
        aadd(aRetProd,cProdcad)
        aadd(aRetProd,nOpc)
        
    Else
        cRet := cOper +" do produto: "+Alltrim(cProdcad)+" - "+" realizada com sucesso!"

        aadd(aRetProd,.T.)
        aadd(aRetProd,cRet)
        aadd(aRetProd,cProdcad)
        aadd(aRetProd,nOpc)
    EndIf
   
    //Desativa o modelo de dados
    oModel:DeActivate()

    //Restaura param. abrir tela para vinculo de perfil tributario
    PutMV("MV_FACAUTO ", cBkpMvPf)

    SB1->( RestArea(aAreaSB1))

Return aRetProd

/*/{Protheus.doc} fGetFormul

	Retorna o formulario proprio (S/N) do documento conforme P25_FORMUL.
	Qualquer valor diferente de S (inclusive vazio) retorna N.

	@author Edson Bella
	@since 04/11/2026
*/
Static Function fGetFormul(_cCgcCao, _cDoc, _cSerie)

Local cAliasFrm := GetNextAlias()
Local cRet      := "N"

    BeginSQL alias cAliasFrm
        SELECT P25.P25_FORMUL FORMUL
        FROM %table:P25% P25
        WHERE P25.P25_CGCCAO = %exp:AvKey(_cCgcCao,"P25_CGCCAO")%
        AND P25.P25_NUMDOC   = %exp:AvKey(_cDoc,"P25_NUMDOC")%
        AND P25.P25_SERIE    = %exp:AvKey(_cSerie,"P25_SERIE")%
        AND P25.%NotDel%
        ORDER BY P25.R_E_C_N_O_
    EndSQL

    If (cAliasFrm)->(!EOF()) .And. Upper(AllTrim((cAliasFrm)->FORMUL)) == "S"
        cRet := "S"
    EndIf

    (cAliasFrm)->(DbCloseArea())

Return cRet

/*/{Protheus.doc} fCancNF

	Exclui (cancela) pelo MATA910 a nota de entrada com formulario proprio = S e cancelada = S
	e grava a data do cancelamento (P25_DATA) em F3_DTCANC e FT_DTCANC.
	Se a nota nao existir no Protheus, inclui pelo MATA910 (opcao 3) com os mesmos acertos da
	inclusao normal e em seguida exclui, na mesma transacao (09/11/2026).

	@author Edson Bella
	@since 05/11/2026
	@history 09/11/2026, Edson Bella, Inclusao da NF antes da exclusao quando nao existir no Protheus.
	@return aRet, array, {lSucesso, cLog}
*/
Static Function fCancNF(aHeadSF1, aColsSD1, cDtCanc, cFornece, cLoja, cDocP25, lContInc, cLogInc, _dtDigit, _dtEmiss, _cEspeci, _cTipoNf)

Local aRet      := {.T., ""}
Local aLogAuto  := {}
Local nAux      := 0
Local cUpd      := ""
Local cLog      := ""
Local cFilNf    := ""
Local cDocNf    := ""
Local cSerNf    := ""
Local lExiste   := .T.                                       // Edson Bella - 09/11/2026
Local lIncluiu  := .F.                                       // Edson Bella - 09/11/2026
Local cBkpMv    := .T.                                       // Edson Bella - 09/11/2026

Default lContInc := .T.
Default cLogInc  := ""

Private lMsErroAuto    := .F.
Private lAutoErrNoFile := .T.
Private lMsHelpAuto    := .T.

    SF1->(DbSetOrder(1))

    If !SF1->(DBSeek(xFilial("SF1") + AvKey(aHeadSF1[3][2],"F1_DOC") + AvKey(aHeadSF1[4][2],"F1_SERIE") + cFornece + cLoja + AvKey(aHeadSF1[1][2],"F1_TIPO")))

        // Edson Bella - 06/11/2026 - Nao localizada com o tipo: tenta somente por documento + serie + fornecedor + loja
        If !Empty(cFornece) .And. SF1->(DBSeek(xFilial("SF1") + AvKey(aHeadSF1[3][2],"F1_DOC") + AvKey(aHeadSF1[4][2],"F1_SERIE") + AvKey(cFornece,"F1_FORNECE") + AvKey(cLoja,"F1_LOJA")))
            aHeadSF1[1][2] := SF1->F1_TIPO                  // Edson Bella - 06/11/2026 - usa o tipo da nota gravada
        Else
            lExiste := .F.                                  // Edson Bella - 09/11/2026 - nota nao existe: sera incluida antes da exclusao
        EndIf

    EndIf

    // Edson Bella - 09/11/2026 - Nota nao existe e o fornecedor/cliente nao foi localizado: nao inclui
    //If !lExiste .And. (!lContInc .Or. Empty(cFornece))   // Edson Bella - 09/11/2026 - lContInc fica .F. quando o produto ja existe; substituido pela linha abaixo
    If !lExiste .And. Empty(cFornece)
        aRet[1] := .F.
        aRet[2] := "- Cancelamento: a NF "+aHeadSF1[3][2]+" Serie: "+aHeadSF1[4][2]+" nao existe no Protheus e nao pode ser incluida para a exclusao"+" / " + CRLF +;
                   "  Chave pesquisada (SF1 indice 1): Filial ["+xFilial("SF1")+"] Doc ["+aHeadSF1[3][2]+"] Serie ["+aHeadSF1[4][2]+"]" +;
                   " Fornecedor ["+cFornece+"] Loja ["+cLoja+"] Tipo ["+aHeadSF1[1][2]+"]" + CRLF +;
                   IIf(Empty(cFornece), "  Fornecedor/cliente nao localizado pelo CNPJ ou tipo da nota nao determinado." + CRLF, "") +;
                   cLogInc
        Return aRet
    EndIf

    // Joni - 18/11/2026 - Chamado 000981 - nota a incluir para o cancelamento ja tem item na SD1 (ou item repetido): nao inclui
    If !lExiste
        cLog := fJaExiste(aHeadSF1, cFornece, cLoja, aColsSD1)
        If !Empty(cLog)
            aRet[1] := .F.
            aRet[2] := "- Cancelamento: a NF "+aHeadSF1[3][2]+" Serie: "+aHeadSF1[4][2]+" nao foi incluida para a exclusao"+" / " + CRLF + cLog + cLogInc
            Return aRet
        EndIf
    EndIf

    BeginTran()

    // Edson Bella - 09/11/2026 - Inclui a nota pela rotina de inclusao (MATA910 opcao 3) antes da exclusao
    If !lExiste

        If _cTipoNf == "D"
            cBkpMv := GetMv("MV_VLDNFO")
            PutMV("MV_VLDNFO", .F.)
        EndIf

        lMsErroAuto := .F.
        MsExecAuto({|x,y,z| MATA910(x,y,z)},aHeadSF1,aColsSD1,3)

        If _cTipoNf == "D"
            PutMV("MV_VLDNFO", cBkpMv)
        EndIf

        If lMsErroAuto

            DisarmTransaction()

            cLog := "- Cancelamento: a NF nao existia no Protheus e ocorreu um erro na inclusao pelo execauto MATA910"+" / " + CRLF
            cLog += cLogInc                                  // Edson Bella - 09/11/2026 - avisos das validacoes do documento (TES etc.)

            aLogAuto := GetAutoGRLog()
            For nAux := 1 To Len(aLogAuto)
                cLog += aLogAuto[nAux]+" / " + CRLF
            Next

            EndTran()

            aRet[1] := .F.
            aRet[2] := cLog
            Return aRet
        EndIf

        //Posiciona na nota incluida e aplica os mesmos acertos da inclusao normal (formulario proprio = S)
        SF1->(DbSetOrder(1))
        SF1->(DBSeek(xFilial("SF1") + AvKey(aHeadSF1[3][2],"F1_DOC") + AvKey(aHeadSF1[4][2],"F1_SERIE") + AvKey(cFornece,"F1_FORNECE") + AvKey(cLoja,"F1_LOJA") + AvKey(aHeadSF1[1][2],"F1_TIPO")))

        fAtuNF(aHeadSF1, _dtDigit, _dtEmiss, _cEspeci, "S")

        lIncluiu := .T.

    EndIf

    cFilNf := SF1->F1_FILIAL
    cDocNf := SF1->F1_DOC
    cSerNf := SF1->F1_SERIE

    lMsErroAuto := .F.                                       // Edson Bella - 09/11/2026
    MsExecAuto({|x,y,z| MATA910(x,y,z)},aHeadSF1,aColsSD1,5)

    If lMsErroAuto

        DisarmTransaction()                                  // Edson Bella - 09/11/2026 - desfaz tambem a inclusao, se houve

        cLog := "- Ocorreu um erro na exclusao (cancelamento) da NF pelo execauto MATA910"+" / " + CRLF
        If lIncluiu
            cLog += "  A inclusao da NF feita para o cancelamento foi desfeita."+" / " + CRLF
        EndIf

        aLogAuto := GetAutoGRLog()
        For nAux := 1 To Len(aLogAuto)
            cLog += aLogAuto[nAux]+" / " + CRLF
        Next

        aRet[1] := .F.
        aRet[2] := cLog

    Else

        //Grava a data do cancelamento enviada no arquivo (P25_DATA)
        If !Empty(cDtCanc)

            cUpd := " UPDATE "+RetSqlName("SF3")+CRLF
            cUpd += " SET F3_DTCANC = '" + cDtCanc + "' " + CRLF
            cUpd += " WHERE D_E_L_E_T_ = ' ' " + CRLF
            cUpd += " 	AND F3_FILIAL	= " + ValToSQL(cFilNf) + CRLF
            cUpd += " 	AND F3_NFISCAL	= " + ValToSQL(cDocNf) + CRLF
            cUpd += " 	AND F3_SERIE	= " + ValToSQL(cSerNf) + CRLF
            cUpd += " 	AND F3_CLIEFOR	= " + ValToSQL(cFornece) + CRLF
            cUpd += " 	AND F3_LOJA		= " + ValToSQL(cLoja)
            TcSqlExec(cUpd)

            cUpd := " UPDATE "+RetSqlName("SFT")+CRLF
            cUpd += " SET FT_DTCANC = '" + cDtCanc + "' " + CRLF
            cUpd += " WHERE D_E_L_E_T_ = ' ' " + CRLF
            cUpd += " 	AND FT_FILIAL	= " + ValToSQL(cFilNf) + CRLF
            cUpd += " 	AND FT_NFISCAL	= " + ValToSQL(cDocNf) + CRLF
            cUpd += " 	AND FT_SERIE	= " + ValToSQL(cSerNf) + CRLF
            cUpd += " 	AND FT_CLIEFOR	= " + ValToSQL(cFornece) + CRLF
            cUpd += " 	AND FT_LOJA		= " + ValToSQL(cLoja)
            TcSqlExec(cUpd)

        EndIf

        aRet[1] := .T.
        aRet[2] := "Documento "+AllTrim(cDocP25)+IIf(lIncluiu, " incluido e", "")+" cancelado (excluido) com sucesso."

    EndIf

    EndTran()

Return aRet

/*/{Protheus.doc} fJaExiste

	Chamado 000981: confere, antes da inclusao pelo MATA910, se a nota ja existe na SF1 (documento + serie +
	cliente/fornecedor + loja, sem o tipo), se ja ha itens na SD1 com a mesma chave (a chave unica da SD1 e
	filial + documento + serie + cliente/fornecedor + loja + item + formulario + item de grade) e se a propria
	nota traz o mesmo item mais de uma vez. Nesses casos o MATA910 caia com ORA-00001 na SD1010_UNQ (error.log)
	e a integracao parava; agora a nota fica com erro na P25 e as demais seguem.

	@author Joni (TOTVS)
	@since 18/11/2026
	@return cMsg, character, vazio quando a nota pode ser incluida; senao o texto para o log da P25
/*/
Static Function fJaExiste(aHeadSF1, cFornece, cLoja, aColsSD1)

Local cMsg     := ""
Local cAliasEx := ""
Local cDoc     := AvKey(aHeadSF1[3][2],"F1_DOC")
Local cSerie   := AvKey(aHeadSF1[4][2],"F1_SERIE")
Local cForn    := AvKey(cFornece,"F1_FORNECE")
Local cLj      := AvKey(cLoja,"F1_LOJA")
Local aItens   := {}
Local cItem    := ""
Local nI       := 0
Local nPos     := 0

    //Cabecalho da nota com qualquer tipo (a checagem anterior procura com o tipo)
    cAliasEx := GetNextAlias()
    BeginSQL alias cAliasEx
        SELECT SF1.F1_TIPO TIPO, SF1.F1_FORMUL FORMUL
        FROM %table:SF1% SF1
        WHERE SF1.F1_FILIAL  = %xfilial:SF1%
        AND   SF1.F1_DOC     = %exp:cDoc%
        AND   SF1.F1_SERIE   = %exp:cSerie%
        AND   SF1.F1_FORNECE = %exp:cForn%
        AND   SF1.F1_LOJA    = %exp:cLj%
        AND   SF1.%NotDel%
    EndSQL
    If (cAliasEx)->(!EOF())
        cMsg += "- A NF: "+cDoc+" Serie: "+cSerie+" ja existe na base (cliente/fornecedor "+cForn+"/"+cLj+", tipo "+(cAliasEx)->TIPO+")"+" / " + CRLF
    EndIf
    (cAliasEx)->(DbCloseArea())

    //Itens da nota ja gravados na SD1 (mesma chave unica: o MATA910 nao consegue gravar o item de novo)
    If Empty(cMsg)
        cAliasEx := GetNextAlias()
        BeginSQL alias cAliasEx
            SELECT COUNT(*) QTD, MIN(SD1.D1_ITEM) ITEMDE, MAX(SD1.D1_ITEM) ITEMATE, MAX(SD1.D1_TIPO) TIPO, MAX(SD1.D1_DTDIGIT) DTDIGIT
            FROM %table:SD1% SD1
            WHERE SD1.D1_FILIAL  = %xfilial:SD1%
            AND   SD1.D1_DOC     = %exp:cDoc%
            AND   SD1.D1_SERIE   = %exp:cSerie%
            AND   SD1.D1_FORNECE = %exp:cForn%
            AND   SD1.D1_LOJA    = %exp:cLj%
            AND   SD1.%NotDel%
        EndSQL
        If (cAliasEx)->(!EOF()) .And. (cAliasEx)->QTD > 0
            cMsg += "- A NF: "+cDoc+" Serie: "+cSerie+" ja tem "+cValToChar((cAliasEx)->QTD)+" item(ns) na SD1 (itens "+AllTrim((cAliasEx)->ITEMDE)+" a "+AllTrim((cAliasEx)->ITEMATE)+;
                    ", tipo "+AllTrim((cAliasEx)->TIPO)+", digitacao "+AllTrim((cAliasEx)->DTDIGIT)+") para o cliente/fornecedor "+cForn+"/"+cLj+;
                    " sem o cabecalho (SF1). A nota nao foi incluida de novo: verifique os itens no Protheus antes de reprocessar."+" / " + CRLF
        EndIf
        (cAliasEx)->(DbCloseArea())
    EndIf

    //Mesmo item mais de uma vez na propria nota (P26)
    For nI := 1 To Len(aColsSD1)
        nPos := AScan(aColsSD1[nI], {|x| AllTrim(x[1]) == "D1_ITEM"})
        If nPos > 0
            cItem := aColsSD1[nI][nPos][2]
            If AScan(aItens, cItem) > 0
                cMsg += "- A NF: "+cDoc+" Serie: "+cSerie+" tem o item "+cItem+" repetido nos itens recebidos (P26)"+" / " + CRLF
            Else
                aAdd(aItens, cItem)
            EndIf
        EndIf
    Next nI

Return cMsg

/*/{Protheus.doc} fAtuNF

	Acertos da nota apos a inclusao pelo MATA910 (mesmo bloco da inclusao normal): datas de
	digitacao/emissao, chave, especie e formulario proprio em SF1, SD1, SF3 e SFT.
	A SF1 deve estar posicionada na nota incluida.

	@author Edson Bella
	@since 09/11/2026
*/
Static Function fAtuNF(aHeadSF1, _dtDigit, _dtEmiss, _cEspeci, cFormul)

Local cUpdDtDig := ""

    cUpdDtDig	:= " UPDATE "+RetSqlName("SF1")+CRLF
    cUpdDtDig	+= " SET F1_DTDIGIT = '" + _dtDigit + "', " + CRLF
    cUpdDtDig	+= "     F1_CHVNFE  = '" + aHeadSF1[9][2] + "', " + CRLF
    cUpdDtDig	+= "     F1_EMISSAO  = '" + _dtEmiss + "', " + CRLF
    cUpdDtDig	+= "     F1_ESPECIE = '" + _cEspeci + "', " + CRLF
    cUpdDtDig	+= "     F1_FORMUL  = '" + cFormul + "' " + CRLF
    cUpdDtDig	+= " WHERE D_E_L_E_T_	= ' ' " + CRLF
    cUpdDtDig	+= " 	AND F1_FILIAL	= " + ValToSQL(SF1->F1_FILIAL) + CRLF
    cUpdDtDig	+= " 	AND F1_DOC		= " + ValToSQL(SF1->F1_DOC) + CRLF
    cUpdDtDig	+= " 	AND F1_SERIE	= " + ValToSQL(SF1->F1_SERIE) + CRLF
    cUpdDtDig	+= " 	AND F1_FORNECE	= " + ValToSQL(SF1->F1_FORNECE) + CRLF
    cUpdDtDig	+= " 	AND F1_LOJA		= " + ValToSQL(SF1->F1_LOJA) +  CRLF
    cUpdDtDig	+= " 	AND F1_TIPO		= " + ValToSQL(SF1->F1_TIPO)
    TcSqlExec(cUpdDtDig)

    cUpdDtDig	:= " UPDATE "+RetSqlName("SD1")+CRLF
    cUpdDtDig	+= " SET D1_DTDIGIT = '" + _dtDigit + "', " + CRLF
    cUpdDtDig	+= "     D1_EMISSAO  = '" + _dtEmiss + "' " + CRLF
    cUpdDtDig	+= " WHERE D_E_L_E_T_	= ' ' " + CRLF
    cUpdDtDig	+= " 	AND D1_FILIAL	= " + ValToSQL(SF1->F1_FILIAL) + CRLF
    cUpdDtDig	+= " 	AND D1_DOC		= " + ValToSQL(SF1->F1_DOC) + CRLF
    cUpdDtDig	+= " 	AND D1_SERIE	= " + ValToSQL(SF1->F1_SERIE) + CRLF
    cUpdDtDig	+= " 	AND D1_FORNECE	= " + ValToSQL(SF1->F1_FORNECE) + CRLF
    cUpdDtDig	+= " 	AND D1_LOJA		= " + ValToSQL(SF1->F1_LOJA)
    TcSqlExec(cUpdDtDig)

    cUpdDtDig	:= " UPDATE "+RetSqlName("SF3")+CRLF
    cUpdDtDig	+= " SET F3_ENTRADA = '" + _dtDigit  + "' ," + CRLF
    cUpdDtDig	+= "     F3_EMISSAO  = '" + _dtEmiss + "', " + CRLF
    cUpdDtDig	+= "     F3_CHVNFE  = '" + aHeadSF1[9][2] + "', " + CRLF
    cUpdDtDig	+= "     F3_ESPECIE = '" + _cEspeci + "', " + CRLF
    cUpdDtDig	+= "     F3_FORMUL  = '" + cFormul + "' " + CRLF
    cUpdDtDig	+= " WHERE D_E_L_E_T_	= ' ' " + CRLF
    cUpdDtDig	+= " 	AND F3_FILIAL	= " + ValToSQL(SF1->F1_FILIAL) + CRLF
    cUpdDtDig	+= " 	AND F3_NFISCAL	= " + ValToSQL(SF1->F1_DOC) + CRLF
    cUpdDtDig	+= " 	AND F3_SERIE	= " + ValToSQL(SF1->F1_SERIE) + CRLF
    cUpdDtDig	+= " 	AND F3_CLIEFOR	= " + ValToSQL(SF1->F1_FORNECE) + CRLF
    cUpdDtDig	+= " 	AND F3_LOJA		= " + ValToSQL(SF1->F1_LOJA)
    TcSqlExec(cUpdDtDig)

    cUpdDtDig	:= " UPDATE "+RetSqlName("SFT")+CRLF
    cUpdDtDig	+= " SET FT_ENTRADA = '" + _dtDigit + "' ," + CRLF
    cUpdDtDig	+= "     FT_EMISSAO  = '" + _dtEmiss + "', " + CRLF
    cUpdDtDig	+= "     FT_CHVNFE  = '" + aHeadSF1[9][2] + "', " + CRLF
    cUpdDtDig	+= "     FT_ESPECIE = '" + _cEspeci + "', " + CRLF
    cUpdDtDig	+= "     FT_FORMUL  = '" + cFormul + "' " + CRLF
    cUpdDtDig	+= " WHERE D_E_L_E_T_	= ' ' " + CRLF
    cUpdDtDig	+= " 	AND FT_FILIAL	= " + ValToSQL(SF1->F1_FILIAL) + CRLF
    cUpdDtDig	+= " 	AND FT_NFISCAL	= " + ValToSQL(SF1->F1_DOC) + CRLF
    cUpdDtDig	+= " 	AND FT_SERIE	= " + ValToSQL(SF1->F1_SERIE) + CRLF
    cUpdDtDig	+= " 	AND FT_CLIEFOR	= " + ValToSQL(SF1->F1_FORNECE) + CRLF
    cUpdDtDig	+= " 	AND FT_LOJA		= " + ValToSQL(SF1->F1_LOJA)
    TcSqlExec(cUpdDtDig)

Return Nil

/*/{Protheus.doc} fDelAnt

	Apos o cancelamento processado com sucesso, exclui o registro anterior do documento
	(importacao original) na P25 e os seus itens na P26. Mantem somente o registro do
	cancelamento (nRecP25) e os itens usados nele (mais recente de cada item).
	Considera o numero do documento com e sem zeros a esquerda.

	@author Edson Bella
	@since 05/11/2026
*/
Static Function fDelAnt(nRecP25, cCgcCao, cDoc, cSerie, cCgc)

Local cAliasDel := ""
Local cDocPad   := PadL(AllTrim(cDoc), 9, "0")
Local cDocSZ    := IIf(Val(cDoc) > 0, cValToChar(Val(cDoc)), AllTrim(cDoc))
Local nQtdP25   := 0
Local nQtdP26   := 0

    BeginTran()

    //Cabecalho anterior (P25)
    cAliasDel := GetNextAlias()

    BeginSQL alias cAliasDel
        SELECT P25.R_E_C_N_O_ RECDEL
        FROM %table:P25% P25
        WHERE P25.P25_CGCCAO = %exp:cCgcCao%
        AND P25.P25_NUMDOC IN ( %exp:AvKey(cDocPad,"P25_NUMDOC")%, %exp:AvKey(cDocSZ,"P25_NUMDOC")% )
        AND P25.P25_SERIE = %exp:cSerie%
        AND P25.P25_CGC = %exp:cCgc%
        AND P25.R_E_C_N_O_ <> %exp:nRecP25%
        AND P25.%NotDel%
    EndSQL

    DbSelectArea('P25')
    While (cAliasDel)->(!EOF())
        P25->(DbGoTo((cAliasDel)->RECDEL))
        RecLock('P25', .F.)
            P25->(DbDelete())
        P25->(MsUnlock())
        nQtdP25++
        (cAliasDel)->(DbSkip())
    EndDo
    (cAliasDel)->(DbCloseArea())

    //Itens anteriores (P26): exclui todos do documento, exceto os itens usados no cancelamento
    cAliasDel := GetNextAlias()

    BeginSQL alias cAliasDel
        SELECT P26.R_E_C_N_O_ RECDEL
        FROM %table:P26% P26
        WHERE P26.P26_CGCCAO = %exp:cCgcCao%
        AND P26.P26_NUMDOC IN ( %exp:AvKey(cDocPad,"P26_NUMDOC")%, %exp:AvKey(cDocSZ,"P26_NUMDOC")% )
        AND P26.P26_SERIE = %exp:cSerie%
        AND P26.P26_CGC = %exp:cCgc%
        AND P26.%NotDel%
        AND P26.R_E_C_N_O_ NOT IN ( SELECT MAX(P26B.R_E_C_N_O_)
                                    FROM %table:P26% P26B
                                    WHERE P26B.P26_NUMDOC = %exp:cDoc%
                                    AND P26B.P26_SERIE = %exp:cSerie%
                                    AND P26B.P26_CGC = %exp:cCgc%
                                    AND P26B.%NotDel%
                                    GROUP BY P26B.P26_ITEM )
    EndSQL

    DbSelectArea('P26')
    While (cAliasDel)->(!EOF())
        P26->(DbGoTo((cAliasDel)->RECDEL))
        RecLock('P26', .F.)
            P26->(DbDelete())
        P26->(MsUnlock())
        nQtdP26++
        (cAliasDel)->(DbSkip())
    EndDo
    (cAliasDel)->(DbCloseArea())

    //Registra no log do cancelamento
    If nQtdP25 > 0 .Or. nQtdP26 > 0
        P25->(DbGoTo(nRecP25))
        RecLock('P25', .F.)
            P25->P25_LOGIMP := AllTrim(P25->P25_LOGIMP) + CRLF + "Registro anterior excluido: P25 (" + cValToChar(nQtdP25) + ") / P26 (" + cValToChar(nQtdP26) + ")."
        P25->(MsUnlock())
    EndIf

    EndTran()

Return Nil
