#Include "Protheus.ch"
#Include "Topconn.ch"

//---------------------------------------------------------------------------
User Function ZFISR003()
Local oReport,  oSection
Private cAliasTMP := GetNextAlias()
Private __cSelNfs := ""
      
oReport:= TReport():New("ZFISR003",;
                        "Entradas",;
                        "ZFISR001R1",;
                        {|oReport|  ReportPrint(oReport)},;
                        "Este relatorio efetua a impressão das notas fiscais de entrada")
oReport:HideParamPage()   //--Desabilita a impressao da pagina de parametros.
oReport:HideHeader()      //--Define que não será impresso o cabeçalho padrão da página
oReport:HideFooter()      //--Define que não será impresso o rodapé padrão da página
oReport:SetDevice(4)      //--Define o tipo de impressão selecionado. Opções: 1-Arquivo,2-Impressora,3-Email,4-Planilha, 5-Html e 6-PDF
oReport:SetPreview(.T.)   //--Define se será apresentada a visualização do relatório antes da impressão física
oReport:SetEnvironment(2) //--Define o ambiente para impressão 	Ambiente: 1-Server e 2-Client
	
//Função Pergunte()
//Esta função permite acessar e editar um grupo de perguntas de programa baseando-se no arquivo SX1. 
//Mostra uma tela contendo um lote de parâmetros a serem respondidos ou confirmados pelo usuário.
//Verifica os parâmetros selecionados via Pergunte
Pergunte(oReport:GetParam(),.T.)
	
oSection := TRSection():New(oReport    ,"Colunas"    ,{cAliasTMP}) 

    TRCell():New( oSection  ,"CgcCpf"       ,cAliasTMP  ,'Cnpj/Cpf'                    )
    TRCell():New( oSection  ,"IncEst"       ,cAliasTMP  ,'Insc.Estadual'               )
    TRCell():New( oSection  ,"TpPessoa"     ,cAliasTMP  ,'Pessoa Fisica/Juridica'      )
    TRCell():New( oSection  ,"EstCli"       ,cAliasTMP  ,'UF'                          )
    TRCell():New( oSection  ,"D1_TES"       ,cAliasTMP  ,'Tes'                         )
    TRCell():New( oSection  ,"F4_FINALID"   ,cAliasTMP  ,'Finalidade TES'              )
    TRCell():New( oSection  ,"C7_OPER"      ,cAliasTMP  ,'TP. Oper'                    )
    TRCell():New( oSection  ,"C7_XREQUIS"   ,cAliasTMP  ,'Requisitante'                )
    TRCell():New( oSection  ,"B1_ORIGEM"    ,cAliasTMP  ,'Origem do Produto'           )
    TRCell():New( oSection  ,"B1_POSIPI"    ,cAliasTMP  ,'NCM'                      , "@!", TamSX3("B1_POSIPI")[1]                           )
    TRCell():New( oSection  ,"B1_EX_NCM"    ,cAliasTMP  ,'Ex-NCM'                      )
    TRCell():New( oSection  ,"F1_TIPIMP"    ,cAliasTMP  ,'Tp. Imp'                     )    
    TRCell():New( oSection  ,"ModVei"       ,cAliasTMP  ,'Modelo Veículo'              )
    TRCell():New( oSection  ,"VRK_OPCION"   ,cAliasTMP  ,'Opcional'                    )
    TRCell():New( oSection  ,"B1_GRUPO"     ,cAliasTMP  ,'Grupo\Linha'                 )
    TRCell():New( oSection  ,"BM_DESC"      ,cAliasTMP  ,'Descrição do Grupo'          )
    TRCell():New( oSection  ,"D1_TOTAL"     ,cAliasTMP  ,'Valor Total Item'            )
    TRCell():New( oSection  ,"D1_CF"        ,cAliasTMP  ,'Cfop'                        ) 
    TRCell():New( oSection  ,"B1_GRTRIB"    ,cAliasTMP  ,"Grp Tribut"				   )      
    TRCell():New( oSection  ,"B1_XGPBEM"   ,cAliasTMP  ,"Grp Bem"	    			   )
    TRCell():New( oSection  ,"FT_VALCONT"   ,cAliasTMP  ,'Valor Contábil'              )
    TRCell():New( oSection  ,"FT_BASEICM"   ,cAliasTMP  ,'Base ICMS'                   )
    TRCell():New( oSection  ,"FT_ALIQICM"   ,cAliasTMP  ,'Aliq. ICMS'                  )
    TRCell():New( oSection  ,"FT_VALICM"    ,cAliasTMP  ,'Valor ICMS'                  )
    TRCell():New( oSection  ,"VlCom"        ,cAliasTMP  ,'Comissão'                    )
    TRCell():New( oSection  ,"FT_BASEIPI"   ,cAliasTMP  ,'Base IPI'                    )
    TRCell():New( oSection  ,"FT_ALIQIPI"   ,cAliasTMP  ,'Aliq. IPI'                   )
    TRCell():New( oSection  ,"FT_VALIPI"    ,cAliasTMP  ,'Valor IPI'                   )
    TRCell():New( oSection  ,"VlIPIPres"    ,cAliasTMP  ,'Credito_Presumido IPI/Frete' )
    TRCell():New( oSection  ,"VlIPIRegi"    ,cAliasTMP  ,'Credito_Regional IPI'        )
    TRCell():New( oSection  ,"FT_BASERET"   ,cAliasTMP  ,'Base Subst'                  )
    TRCell():New( oSection  ,"FT_ICMSRET"   ,cAliasTMP  ,'Valor Subst'                 )
    TRCell():New( oSection  ,"FT_BASEPIS"   ,cAliasTMP  ,'Base Pis Apuração'           )
    TRCell():New( oSection  ,"FT_ALIQPIS"   ,cAliasTMP  ,'Aliq. Pis Apuração'          )
    TRCell():New( oSection  ,"FT_VALPIS"    ,cAliasTMP  ,'Valor Pis Apuração'          )
    TRCell():New( oSection  ,"FT_BASECOF"   ,cAliasTMP  ,'Base Cofins Apuração'        )
    TRCell():New( oSection  ,"FT_ALIQCOF"   ,cAliasTMP  ,'Aliq. Cofins Apuração'       )
    TRCell():New( oSection  ,"FT_VALCOF"    ,cAliasTMP  ,'Valor Cofins Apuração'       )
    TRCell():New( oSection  ,"FT_BASEPS3"   ,cAliasTMP  ,'Base Pis ST ZFM'             )
    TRCell():New( oSection  ,"FT_ALIQPS3"   ,cAliasTMP  ,'Aliq. Pis ST ZFM'            )
    TRCell():New( oSection  ,"FT_VALPS3"    ,cAliasTMP  ,'Vl. Pis ST ZFM'              )
    TRCell():New( oSection  ,"FT_BASECF3"   ,cAliasTMP  ,'Base Cof ST ZFM'             )
    TRCell():New( oSection  ,"FT_ALIQCF3"   ,cAliasTMP  ,'Aliq. Cof ST ZFM'            )
    TRCell():New( oSection  ,"FT_VALCF3"    ,cAliasTMP  ,'Vl. Cof ST ZFM'              )
    TRCell():New( oSection  ,"FT_DIFAL"     ,cAliasTMP  ,'ICMS Difal'                  )
    TRCell():New( oSection  ,"FT_CLASFIS"   ,cAliasTMP  ,'CST ICMS'                    )
    TRCell():New( oSection  ,"FT_CTIPI"     ,cAliasTMP  ,'CST IPI'                     )
    TRCell():New( oSection  ,"FT_CSTPIS"    ,cAliasTMP  ,'CST PIS'                     )
    TRCell():New( oSection  ,"FT_CSTCOF"    ,cAliasTMP  ,'CST COFINS'                  )
    TRCell():New( oSection  ,"F4_ICM"       ,cAliasTMP  ,'Calcula ICMS'                )
    TRCell():New( oSection  ,"F4_CREDICM"   ,cAliasTMP  ,'Credita ICMS'                )
    TRCell():New( oSection  ,"F4_IPI"       ,cAliasTMP  ,'Calcula IPI'                 )
    TRCell():New( oSection  ,"F4_CREDIPI"   ,cAliasTMP  ,'Credita IPI'                 )
    TRCell():New( oSection  ,"D1_DOC"       ,cAliasTMP  ,'Nota Fiscal'                 )
    TRCell():New( oSection  ,"NfPref"       ,cAliasTMP  ,'Nf. Prefeitura'              )
    TRCell():New( oSection  ,"D1_SERIE"     ,cAliasTMP  ,'Série'                       )
    TRCell():New( oSection  ,"F1_ESPECIE"   ,cAliasTMP  ,'Espécie'                     )
    TRCell():New( oSection  ,"F1_TIPIMP"    ,cAliasTMP  ,'Tp. Imp'                     )    
    TRCell():New( oSection  ,"ModNot"       ,cAliasTMP  ,'Modelo'                      )
    TRCell():New( oSection  ,"D1_DTDIGIT"   ,cAliasTMP  ,'Dt. de Entrada'              )
    TRCell():New( oSection  ,"D1_EMISSAO"   ,cAliasTMP  ,'Dt. de Emissão'              )
    TRCell():New( oSection  ,"D1_FORNECE"   ,cAliasTMP  ,'Fornecedor\Cliente'          )
    TRCell():New( oSection  ,"GRP_TRIB"     ,cAliasTMP  ,'Grupo Tributario'            )
    TRCell():New( oSection  ,"D1_LOJA"      ,cAliasTMP  ,'Loja'                        )
    TRCell():New( oSection  ,"CliFor"       ,cAliasTMP  ,'Nome'                        )
    TRCell():New( oSection  ,"Chassi"       ,cAliasTMP  ,'Chassi'                      )
    TRCell():New( oSection  ,"D1_COD"       ,cAliasTMP  ,'Cód.Produto'                 )
    TRCell():New( oSection  ,"B1_DESC"      ,cAliasTMP  ,'Descrição do Produto'        )
    TRCell():New( oSection  ,"DescrCient"   ,cAliasTMP  ,'Descrição Científico'        )
    TRCell():New( oSection  ,"B1_XDESCL1"   ,cAliasTMP  ,'Descrição Longa'             )
    TRCell():New( oSection  ,"D1_UM"        ,cAliasTMP  ,'Un Medida'                   )
    TRCell():New( oSection  ,"D1_QUANT"     ,cAliasTMP  ,'Quant.'                      )
    TRCell():New( oSection  ,"D1_VUNIT"     ,cAliasTMP  ,'Valor Unit. Item'            )
    //TRCell():New( oSection  ,"F1_DESCONT"   ,cAliasTMP  ,'Desconto Item'               )
    TRCell():New( oSection  ,"FT_DESCONT"   ,cAliasTMP  ,'Desconto Item'               ) 
    TRCell():New( oSection  ,"D1_VALFRE"    ,cAliasTMP  ,'Frete'                       )
    TRCell():New( oSection  ,"D1_DESPESA"   ,cAliasTMP  ,'Despesas Acessorias'         )
    TRCell():New( oSection  ,"D1_SEGURO"    ,cAliasTMP  ,'Seguro'                      )
    TRCell():New( oSection  ,"D1_VALACRS"   ,cAliasTMP  ,'Acrescimo'                   )
    TRCell():New( oSection  ,"D1_CUSTO"     ,cAliasTMP  ,'Custo'                       )
    TRCell():New( oSection  ,"FT_ICMSCOM"   ,cAliasTMP  ,'Valor do Dif. de Aliq.'      )
    TRCell():New( oSection  ,"YD_PER_II"    ,cAliasTMP  ,'Aliq. II'                    )
    TRCell():New( oSection  ,"D1_II"        ,cAliasTMP  ,'Valor II'                    )
    TRCell():New( oSection  ,"D1_CONHEC"    ,cAliasTMP  ,'Num. Conhecimento'           )
    TRCell():New( oSection  ,"W6_DI_NUM"    ,cAliasTMP  ,'Num. DI'                     )
    TRCell():New( oSection  ,"W6_DTREG_D"   ,cAliasTMP  ,'Data DI'                     )
    TRCell():New( oSection  ,"D1_CONTA"     ,cAliasTMP  ,'Conta Contábil'              )
    TRCell():New( oSection  ,"CT1_DESC01"   ,cAliasTMP  ,'Desc.Conta Contábil'         )
    TRCell():New( oSection  ,"D1_CC"        ,cAliasTMP  ,'Centro de Custo'             )
    TRCell():New( oSection  ,"CTT_XTPROC"   ,cAliasTMP  ,'Tp.Process CC'               )
    TRCell():New( oSection  ,"D1_FILIAL"    ,cAliasTMP  ,'Empresa'                     )
    TRCell():New( oSection  ,"Situacao"     ,cAliasTMP  ,'Situação'                    )
    TRCell():New( oSection  ,"TpNF"         ,cAliasTMP  ,'Tipo Nota Fiscal'            )
    TRCell():New( oSection  ,"FT_FORMUL"    ,cAliasTMP  ,'Formulario'                  )
    TRCell():New( oSection  ,"FT_CHVNFE"    ,cAliasTMP  ,'Chave Nota Fiscal'           )
    TRCell():New( oSection  ,"Protocolo"    ,cAliasTMP  ,'Protocolo'                   )
    TRCell():New( oSection  ,"D1_NFORI"     ,cAliasTMP  ,'Nota Fiscal Origem'          )
    TRCell():New( oSection  ,"DescTipo"     ,cAliasTMP  ,'Tipo Cli\For'                )
    TRCell():New( oSection  ,"TpCliFor"     ,cAliasTMP  ,'Cli\For'                     )
    TRCell():New( oSection  ,"X5_DESCRI"    ,cAliasTMP  ,'Estado'                      )
    TRCell():New( oSection  ,"CC2_MUN"      ,cAliasTMP  ,'Município'                   )
    TRCell():New( oSection  ,"B1_CEST"      ,cAliasTMP  ,'CEST'                        )
    TRCell():New( oSection  ,"DesMod"       ,cAliasTMP  ,'Descr. Modelo Veículo'       )
    TRCell():New( oSection  ,"ComVei"       ,cAliasTMP  ,'Combustível Veículo'         )
    TRCell():New( oSection  ,"F4_TEXTO"     ,cAliasTMP  ,'Descrição CFOP'              )
    TRCell():New( oSection  ,"F1_CODNFE"    ,cAliasTMP  ,'Cód.Verificação'             )
    TRCell():New( oSection  ,"Ambiente"     ,cAliasTMP  ,'Ambiente'                    )
    TRCell():New( oSection  ,"FT_BASEIRR"   ,cAliasTMP  ,'Base Irrf Retenção'          )
    TRCell():New( oSection  ,"FT_ALIQIRR"   ,cAliasTMP  ,'Aliq. Irrf Retenção'         )
    TRCell():New( oSection  ,"FT_VALIRR"    ,cAliasTMP  ,'Irrf Retenção'               )
    TRCell():New( oSection  ,"FT_BASEINS"   ,cAliasTMP  ,'Base Inss'                   )
    TRCell():New( oSection  ,"FT_ALIQINS"   ,cAliasTMP  ,'Aliq. Inss'                  )
    TRCell():New( oSection  ,"D1_ABATINS"   ,cAliasTMP  ,'Inss Recolhido'              )
    TRCell():New( oSection  ,"FT_VALINS"    ,cAliasTMP  ,'Valor Inss'                  )
    TRCell():New( oSection  ,"D1_BASEISS"   ,cAliasTMP  ,'Base Iss'                    )
    TRCell():New( oSection  ,"D1_ALIQISS"   ,cAliasTMP  ,'Aliq. Iss'                   )
    TRCell():New( oSection  ,"D1_ABATISS"   ,cAliasTMP  ,'Iss Serviços'                )
    TRCell():New( oSection  ,"D1_ABATMAT"   ,cAliasTMP  ,'Iss Materiais'               )
    TRCell():New( oSection  ,"D1_VALISS"    ,cAliasTMP  ,'Valor Iss'                   )
    //TRCell():New( oSection  ,"F1_ISS"       ,cAliasTMP  ,'ISS Duplicata'               ) 
    TRCell():New( oSection  ,"E2_VALOR"     ,cAliasTMP  ,'ISS Duplicata'               )
    TRCell():New( oSection  ,"D1_AVLINSS"   ,cAliasTMP  ,'Inss Serviços'               )
    TRCell():New( oSection  ,"FT_BASECSL"   ,cAliasTMP  ,'Base Csll'                   )
    TRCell():New( oSection  ,"FT_ALIQCSL"   ,cAliasTMP  ,'Aliq. Csll'                  )
    TRCell():New( oSection  ,"FT_VALCSL"    ,cAliasTMP  ,'Valor Csll'                  )
    TRCell():New( oSection  ,"FT_BRETPIS"   ,cAliasTMP  ,'Base Pis Retenção'           )
    TRCell():New( oSection  ,"FT_ARETPIS"   ,cAliasTMP  ,'Aliq. Pis Retenção'          )
    TRCell():New( oSection  ,"FT_VRETPIS"   ,cAliasTMP  ,'Valor Pis Retenção'          )
    TRCell():New( oSection  ,"FT_BRETCOF"   ,cAliasTMP  ,'Base Cofins Retenção'        )
    TRCell():New( oSection  ,"FT_ARETCOF"   ,cAliasTMP  ,'Aliq. Cofins Retenção'       )
    TRCell():New( oSection  ,"FT_VRETCOF"   ,cAliasTMP  ,'Valor Cofins Retenção'       )
    TRCell():New( oSection  ,"F1_MENNOTA"   ,cAliasTMP  ,'Msgn Nota Fiscal'            )
    TRCell():New( oSection  ,"LogInc"       ,cAliasTMP  ,'Log. de Inclusão'            )
    TRCell():New( oSection  ,"LogAlt"       ,cAliasTMP  ,'Log. de Alteração'           )
    TRCell():New( oSection  ,"DtLogAlt"     ,cAliasTMP  ,'Dt. Log. de Alteração'       )
    TRCell():New( oSection  ,"C7_NUM"       ,cAliasTMP  ,'Num. Pedido Compra'          )
    TRCell():New( oSection  ,"CodNatur"     ,cAliasTMP  ,'Natureza Financeira'         )
    TRCell():New( oSection  ,"D1_TNATREC"   ,cAliasTMP  ,'Tab. Nat. Receita'           )
    TRCell():New( oSection  ,"D1_ITEMCTA"   ,cAliasTMP  ,'Item Contábil'               )
    TRCell():New( oSection  ,"F3_ISENICM"   ,cAliasTMP  ,'ICMS Isento'                 )
    TRCell():New( oSection  ,"F3_OUTRICM"   ,cAliasTMP  ,'ICMS Outros'                 )
    TRCell():New( oSection  ,"F3_ISENIPI"   ,cAliasTMP  ,'IPI Isento'                  )
    TRCell():New( oSection  ,"F3_OUTRIPI"   ,cAliasTMP  ,'IPI Outros'                  )
    TRCell():New( oSection  ,"D1_PESO"      ,cAliasTMP  ,'Peso Total'                  )
    TRCell():New( oSection  ,"FT_CODBCC"    ,cAliasTMP  ,'Natureza Base de Calculo'    )
    TRCell():New( oSection  ,"FT_INDNTFR"   ,cAliasTMP  ,'Natureza Frete'              )
    TRCell():New( oSection  ,"F1_UFORITR"   ,cAliasTMP  ,'UF Origem do Transporte'     )
    TRCell():New( oSection  ,"F1_MUORITR"   ,cAliasTMP  ,'Mun. Orig. do Transporte'    )
    TRCell():New( oSection  ,"F1_UFDESTR"   ,cAliasTMP  ,'UF Destino do Transporte'    )
    TRCell():New( oSection  ,"F1_MUDESTR"   ,cAliasTMP  ,'Mun. Dest. do Transporte'    )
    TRCell():New( oSection  ,"MsgSefaz"     ,cAliasTMP  ,'Msgn Sefaz'                  )
    TRCell():New( oSection  ,"F4_DUPLIC"    ,cAliasTMP  ,'Gera Duplicata'              )
    TRCell():New( oSection  ,"W9_TX_FOB"    ,cAliasTMP  ,'Taxa Cambial'                )
    TRCell():New( oSection  ,"SFT.R_E_C_N_O_",cAliasTMP ,'SFTREC'                      )
    // --- CAMPO VIRTUAL (Posicionado) ---
    // Vamos trazer a descrição do grupo (SBM)
    TRCell():New( oSection , "V_OPER", "SC7", "Operacao", , 20)
    oReport:PrintDialog()

Return 

//-----------------------------------
Static Function  ReportPrint(oReport)

    Local oSection      := oReport:Section(1)
	Local cDescTipo		:= ""
	Local cLogInc		:= ""
	Local cLogAlt		:= ""
	Local cDtLogAlt		:= ""
	Local cSituacao		:= ""
	Local cComVei		:= ""
	Local cModVei		:= ""
	Local cDesMod		:= ""
	Local cCliFor		:= ""
    Local cGRPTRIB      := ""
	Local cCgcCpf		:= ""
	Local cIncEst		:= ""
	Local cEstCli		:= ""
	Local cCodMun		:= ""
	Local cTpCliFor		:= ""
	Local cTpPessoa		:= ""

	Local cTpNF			:= ""
	Local nVlIPIRegi	:= 0
	Local nVlIPIPres	:= 0
	Local cCodNatur		:= ""
	Local cCodChassi	:= ""
	Local nVlCom		:= 0
    Local nValISS       := 0

    //Monta Tmp
    ZTmpRadio1()

	oReport:SetMeter( Contar(cAliasTMP,"!Eof()") )
	// Secção 1
	oSection:Init()

    SF1->( DbSetOrder(1) ) // F1_FILIAL+F1_DOC+F1_SERIE+F1_FORNECE+F1_LOJA+F1_TIPO
    VV2->( DbSetOrder(7) ) // VV2_FILIAL+VV2_PRODUT
    SA1->( DbSetOrder(1) ) // A1_FILIAL+A1_COD+A1_LOJA
    SA2->( DbSetOrder(1) ) // A2_FILIAL+A2_COD+A2_LOJA
    CDA->( DbSetOrder(1) ) // CDA_FILIAL+CDA_TPMOVI+CDA_ESPECI+CDA_FORMUL+CDA_NUMERO+CDA_SERIE+CDA_CLIFOR+CDA_LOJA+CDA_NUMITE
    SE1->( DbSetOrder(2) ) // E1_FILIAL+E1_CLIENTE+E1_LOJA+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO
    SE2->( DbSetOrder(6) ) // E2_FILIAL+E2_FORNECE+E2_LOJA+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO
    SC6->( DbSetOrder(4) ) // C6_FILIAL+C6_NOTA+C6_SERIE
    SC7->( DbSetOrder(1) ) // C7_FILIAL+C7_NUM+C7_ITEM+C7_SEQUEN

    DbSelectArea((cAliasTMP))
    (cAliasTMP)->(dbGoTop())
    While (cAliasTMP)->(!EoF()) .And. !oReport:Cancel()

        // Incrementa a mensagem na régua.
        oReport:IncMeter()

        // TRATAMENTO PARA BUSCAR O LOG DO USUÁRIO.
        cLogInc 	:= ""
        cLogAlt		:= ""
        cDtLogAlt 	:= "" 
        /* teste de performace
        If SF1->(MsSeek( (cAliasTMP)->D1_FILIAL + (cAliasTMP)->D1_DOC + (cAliasTMP)->D1_SERIE + (cAliasTMP)->D1_FORNECE + (cAliasTMP)->D1_LOJA ))
            cLogInc		:= FWLeUserLg("F1_USERLGI")
            cLogAlt		:= FWLeUserLg("F1_USERLGA")
            cDtLogAlt	:= FWLeUserLg("F1_USERLGA", 2)
        EndIf
        */
        // Busca o Status da Nota Fiscal.
        cSituacao	:= ""
        Do Case
            Case Empty( (cAliasTMP)->F1_STATUS )
                cSituacao	:= "Docto. nao Classificado"
            Case (cAliasTMP)->F1_STATUS == "B"
                cSituacao	:= "Docto. Bloqueado"
            Case (cAliasTMP)->F1_STATUS == "C"
                cSituacao	:= "Doc. C/Bloq. de Mov."
            Case (cAliasTMP)->F1_TIPO == "N"
                cSituacao	:= "Docto. Normal"
            Case (cAliasTMP)->F1_TIPO == "P"
                cSituacao	:= "Docto. de Compl. IPI"
            Case (cAliasTMP)->F1_TIPO == "I"
                cSituacao	:= "Docto. de Compl. ICMS"
            Case (cAliasTMP)->F1_TIPO == "C"
                cSituacao	:= "Docto. de Compl. Preco/Frete/Desp. Imp."
            Case (cAliasTMP)->F1_TIPO == "B"
                cSituacao	:= "Docto. de Beneficiamento"
            Case (cAliasTMP)->F1_TIPO == "D"
                cSituacao	:= "Docto. de Devolucao"
            OtherWise
                cSituacao	:= ""
        EndCase

        // Busca o Modelo do Veiculo
        cModVei		:= ""
        cDesMod		:= ""
        cComVei 	:= ""
        If VV2->(MsSeek( xFilial("VV2") + (cAliasTMP)->D1_COD ))
            cModVei	:= AllTrim( VV2->VV2_MODVEI )
            cDesMod	:= AllTrim( VV2->VV2_DESMOD )
            cComVei	:= X3Combo( "VV2_COMVEI"	,VV2->VV2_COMVEI	)
        Endif

        cCliFor 	:= ""
        cCgcCpf		:= ""
        cIncEst		:= ""
        cDescTipo	:= ""
        cTpCliFor	:= ""
        cTpPessoa	:= ""
        cGRPTRIB    := ""
        nValISS     := 0

        If (cAliasTMP)->F1_TIPO $ "B|D" // Benefeciamento ou devolução
            If SA1->(MsSeek( xFilial("SA1") + (cAliasTMP)->D1_FORNECE + (cAliasTMP)->D1_LOJA ))
                cCliFor		:= SA1->A1_NOME
                cIncEst 	:= SA1->A1_INSCR
                cCgcCpf 	:= IIF( Len( Alltrim( SA1->A1_CGC) )>11 ,Transform( SA1->A1_CGC ,"@R 99.999.999/9999-99" ) ,Transform( SA1->A1_CGC ,"@R 999.999.999-99" ) ) 
                cEstCli 	:= SA1->A1_EST
                cCodMun		:= SA1->A1_COD_MUN
                cTpCliFor	:= "Cliente"
                cGRPTRIB    := SA1->A1_GRPTRIB
                If SA1->A1_PESSOA == "J"
                    cTpPessoa := "Juridico"
                ElseIf SA1->A1_PESSOA == "F"
                    cTpPessoa := "Fisico"
                Else
                    cTpPessoa := ""
                Endif

                // Busca o Tipo do Cliente.
                Do Case
                    Case SA1->A1_TIPO == "F"
                        cDescTipo	:= "Cons.Final"
                    Case SA1->A1_TIPO == "L"
                        cDescTipo	:= "Produtor Rural"
                    Case SA1->A1_TIPO == "R"
                        cDescTipo	:= "Revendedor"
                    Case SA1->A1_TIPO == "S"
                        cDescTipo	:= "Solidario"
                    Case SA1->A1_TIPO == "X"
                        cDescTipo	:= "Exportacao"
                    OtherWise
                        cDescTipo	:= ""
                EndCase

                //--Posiciono no titulo a receber para pegar a natureza financeira
                cCodNatur := ""
                If SE1->( MsSeek( FWxFilial('SE1') + (cAliasTMP)->( D1_FORNECE + D1_LOJA + D1_SERIE + D1_DOC  ) ) )
                    //--Posiciono no primeiro registro lógico porque mesmo que existam parcelas a natureza ira se repetir nos demais registros
                    //SE1->( DbGoTop() )
                    cCodNatur := SE1->E1_NATUREZ
                EndIf

                cCodChassi 	:= ""
                nVlCom		:= 0
                If SC6->( MsSeek(FWxFilial('SC6') + (cAliasTMP)->D1_NFORI + (cAliasTMP)->D1_SERIORI ) )
                    cCodChassi 	:= SC6->C6_CHASSI
                    nVlCom		:= SC6->C6_XVLCOM
                EndIf
            Else
                cCliFor		:= "CLIENTE NÃO ENCONTRADO NA BASE DE DADOS"
                cIncEst 	:= ""
                cCgcCpf 	:= ""
                cDescTipo	:= ""
                cEstCli		:= ""
                cCodMun		:= ""
                cTpCliFor	:= "Cliente"
                cTpPessoa	:= ""
                cGRPTRIB    := ""
            EndIf
        Else
            If SA2->(MsSeek( xFilial("SA2") + (cAliasTMP)->D1_FORNECE + (cAliasTMP)->D1_LOJA ))
                cCliFor		:= SA2->A2_NOME
                cIncEst 	:= SA2->A2_INSCR
                cCgcCpf 	:= IIF( Len( Alltrim( SA2->A2_CGC) )>11 ,Transform( SA2->A2_CGC ,"@R 99.999.999/9999-99" ) ,Transform( SA2->A2_CGC ,"@R 999.999.999-99" ) ) 
                cEstCli		:= SA2->A2_EST
                cCodMun		:= SA2->A2_COD_MUN
                cTpCliFor	:= "Fornecedor"
                cGRPTRIB    := SA2->A2_GRPTRIB
                // Busca o Tipo do Fornecedor.
                If SA2->A2_TIPO == "J"
                    cDescTipo := "Juridico"
                ElseIf SA2->A2_TIPO == "F"
                    cDescTipo := "Fisico"
                ElseIf SA2->A2_TIPO == "X"
                    cDescTipo := "Outros"
                Else
                    cDescTipo := ""
                Endif

                cTpPessoa := cDescTipo

                //--Posiciono no titulo a pagar para pegar a natureza financeira
                cCodNatur := ""
                nValISS   := 0
               
                If SE2->( MsSeek( FWxFilial('SE2') + (cAliasTMP)->( D1_FORNECE + D1_LOJA + D1_SERIE + D1_DOC  ) ) )
                    //--Posiciono no primeiro registro lógico porque mesmo que existam parcelas a natureza ira se repetir nos demais registros
                    cCodNatur := SE2->E2_NATUREZ
                EndIf

                If SE2->( MsSeek( FWxFilial('SE2') + "01108 " + "00" + (cAliasTMP)->(D1_SERIE + D1_DOC) ) ) 
                    IF SE2->E2_TIPO = 'ISS'
                        nValISS   := SE2->E2_VALOR
                    ENDIF
                EndIf
                
            Else
                cCliFor		:= "FORNECEDOR NÃO ENCONTRADO NA BASE DE DADOS"
                cIncEst 	:= ""
                cCgcCpf		:= ""
                cDescTipo	:= ""
                cEstCli		:= ""
                cCodMun		:= ""
                cTpCliFor	:= "Fornecedor"
                cTpPessoa	:= ""
                cGRPTRIB    := ""
            EndIf
        EndIf

        //Verifica o tipo da Nota Fiscal
        cTpNF := ""
        Do Case
            Case (cAliasTMP)->F1_TIPO == "N"
                cTpNF	:= "NF Normal"
            Case (cAliasTMP)->F1_TIPO == "P"
                cTpNF	:= "NF de Compl. IPI"
            Case (cAliasTMP)->F1_TIPO== "I"
                cTpNF	:= "NF de Compl. ICMS"
            Case (cAliasTMP)->F1_TIPO == "C"
                cTpNF	:= "NF de Compl. Preco/Frete"
            Case (cAliasTMP)->F1_TIPO == "B"
                cTpNF	:= "NF de Beneficiamento"
            Case (cAliasTMP)->F1_TIPO == "D"
                cTpNF	:= "NF de Devolucao"
            OtherWise
                cTpNF	:= "Tipo não encontrado"
        EndCase


        //Lógica do Campo Virtual (Virtual Field Logic)
        cDescGrp := Posicione("SX5", 1, FWxFilial("SX5") + "DJ" + SC7->C7_OPER, "X5_DESCRI")


        nVlIPIRegi := 0
        nVlIPIPres := 0
        //-- Retorna Valor de IPI regional e presumido
        zRel0003(@nVlIPIRegi, @nVlIPIPres, (cAliasTMP)->F1_ESPECIE, (cAliasTMP)->F1_DOC, (cAliasTMP)->F1_SERIE,;
                (cAliasTMP)->D1_FORNECE, (cAliasTMP)->D1_LOJA, (cAliasTMP)->D1_ITEM )

         oSection:Cell( "CgcCpf"    ):SetValue( cCgcCpf                                                                                                     ) //--Cnpj/Cpf 
         oSection:Cell( "IncEst"    ):SetValue( cIncEst                                                                                                     ) //--Insc.Estadual
         oSection:Cell( "TpPessoa"  ):SetValue( cTpPessoa                                                                                                   ) //--Pessoa Fisica/Juridica
         oSection:Cell( "EstCli"    ):SetValue( cEstCli                                                                                                     ) //--UF
         oSection:Cell( "D1_TES"    ):SetValue( (cAliasTMP)->D1_TES                                                                                         ) //--Tes
         oSection:Cell( "F4_FINALID"):SetValue( Alltrim( (cAliasTMP)->F4_FINALID )                                                                          ) //--Finalidade TES  
         oSection:Cell( "C7_OPER"   ):SetValue( AllTrim( (cAliasTMP)->C7_OPER )                                                                             ) //--Tipo Operação
         oSection:Cell( "C7_XREQUIS"):SetValue( AllTrim( (cAliasTMP)->C7_XREQUIS )                                                                          ) //--Nome Requisitante
         oSection:Cell( "B1_ORIGEM" ):SetValue( AllTrim( (cAliasTMP)->B1_ORIGEM )                                                                           ) //--Origem do Produto
         oSection:Cell( "B1_POSIPI" ):SetValue( AllTrim( (cAliasTMP)->B1_POSIPI )                                                                           ) //--NCM
         oSection:Cell( "B1_EX_NCM" ):SetValue( AllTrim( (cAliasTMP)->B1_EX_NCM )                                                                           ) //--Ex-NBM
         oSection:Cell( "F1_TIPIMP" ):SetValue( AllTrim( (cAliasTMP)->F1_TIPIMP )                                                                           ) //--Tipo Importação
         oSection:Cell( "ModVei"    ):SetValue( AllTrim( cModVei )                                                                                          ) //--Modelo Veículo
         oSection:Cell( "F1_TIPIMP" ):SetValue( AllTrim( (cAliasTMP)->F1_TIPIMP )                                                                           ) //--Tipo Importação
         oSection:Cell( "VRK_OPCION"):SetValue( AllTrim( (cAliasTMP)->VRK_OPCION )                                                                          ) //--Opcional
         oSection:Cell( "B1_GRUPO"  ):SetValue( AllTrim( (cAliasTMP)->B1_GRUPO )                                                                            ) //--Grupo\Linha
         oSection:Cell( "B1_XGPBEM" ):SetValue( AllTrim( (cAliasTMP)->B1_XGPBEM )                                                                          ) //--Grupo Bem
         oSection:Cell( "BM_DESC"   ):SetValue( AllTrim( Posicione("SBM",1,xFilial("SBM")+(cAliasTMP)->B1_GRUPO,"BM_DESC") )                                ) //--Descrição do Grupo
         oSection:Cell( "D1_TOTAL"  ):SetValue( (cAliasTMP)->D1_TOTAL                                                                                       ) //--Valor Total Item
         oSection:Cell( "D1_CF"     ):SetValue( (cAliasTMP)->D1_CF                                                                                          ) //--Cfop
         oSection:Cell( "FT_VALCONT"):SetValue( (cAliasTMP)->FT_VALCONT                                                                                     ) //--Valor Contábil
         oSection:Cell( "FT_BASEICM"):SetValue( iif( !Alltrim((cAliasTMP)->F1_ESPECIE) $ "RPS|NFS", (cAliasTMP)->FT_BASEICM , 0)                            ) //(cAliasTMP)->FT_BASEICM   ) //--Base ICMS
         oSection:Cell( "FT_ALIQICM"):SetValue( iif( !Alltrim((cAliasTMP)->F1_ESPECIE) $ "RPS|NFS", (cAliasTMP)->FT_ALIQICM , 0)                            ) //(cAliasTMP)->FT_ALIQICM   ) //--Aliq. ICMS
         oSection:Cell( "FT_VALICM" ):SetValue( iif( !Alltrim((cAliasTMP)->F1_ESPECIE) $ "RPS|NFS", (cAliasTMP)->FT_VALICM  , 0)                            )//(cAliasTMP)->FT_VALICM     ) //--Valor ICMS
         oSection:Cell( "VlCom"     ):SetValue( IIF( (cAliasTMP)->F1_TIPO $ "B|D" , nVlCom , 0 )                                                            ) //--Comissão
         oSection:Cell( "FT_BASEIPI"):SetValue( (cAliasTMP)->FT_BASEIPI                                                                                     ) //--Base IPI					
         oSection:Cell( "FT_ALIQIPI"):SetValue( (cAliasTMP)->FT_ALIQIPI                                                                                     ) //--Aliq. IPI			
         oSection:Cell( "FT_VALIPI" ):SetValue( (cAliasTMP)->FT_VALIPI                                                                                      ) //--Valor IPI
         oSection:Cell( "VlIPIPres" ):SetValue( nVlIPIPres                                                                                                  ) //--Credito_Presumido IPI/Frete
         oSection:Cell( "VlIPIRegi" ):SetValue( nVlIPIRegi                                                                                                  ) //--Credito_Regional IPI
         oSection:Cell( "FT_BASERET"):SetValue( (cAliasTMP)->FT_BASERET                                                                                     ) //--Base Subst
         oSection:Cell( "FT_ICMSRET"):SetValue( (cAliasTMP)->FT_ICMSRET                                                                                     ) //--Valor Subst
         oSection:Cell( "FT_BASEPIS"):SetValue( (cAliasTMP)->FT_BASEPIS                                                                                     ) //--Base Pis Apuração
         oSection:Cell( "FT_ALIQPIS"):SetValue( (cAliasTMP)->FT_ALIQPIS                                                                                     ) //--Aliq. Pis Apuração
         oSection:Cell( "FT_VALPIS" ):SetValue( (cAliasTMP)->FT_VALPIS                                                                                      ) //--Valor Pis Apuração
         oSection:Cell( "FT_BASECOF"):SetValue( (cAliasTMP)->FT_BASECOF                                                                                     ) //--Base Cofins Apuração
         oSection:Cell( "FT_ALIQCOF"):SetValue( (cAliasTMP)->FT_ALIQCOF                                                                                     ) //--Aliq. Cofins Apuração
         oSection:Cell( "FT_VALCOF" ):SetValue( (cAliasTMP)->FT_VALCOF                                                                                      ) //--Valor Cofins Apuração
         oSection:Cell( "FT_BASEPS3"):SetValue( (cAliasTMP)->FT_BASEPS3                                                                                     ) //--Base Pis ST ZFM
         oSection:Cell( "FT_ALIQPS3"):SetValue( (cAliasTMP)->FT_ALIQPS3                                                                                     ) //--Aliq. Pis ST ZFM
         oSection:Cell( "FT_VALPS3" ):SetValue( (cAliasTMP)->FT_VALPS3                                                                                      ) //--Vl. Pis ST ZFM
         oSection:Cell( "FT_BASECF3"):SetValue( (cAliasTMP)->FT_BASECF3                                                                                     ) //--Base Cof ST ZFM
         oSection:Cell( "FT_ALIQCF3"):SetValue( (cAliasTMP)->FT_ALIQCF3                                                                                     ) //--Aliq. Cof ST ZFM
         oSection:Cell( "FT_VALCF3" ):SetValue( (cAliasTMP)->FT_VALCF3                                                                                      ) //--Vl. Cof ST ZFM
         oSection:Cell( "FT_DIFAL"  ):SetValue( (cAliasTMP)->FT_DIFAL                                                                                       ) //--ICMS Difal
         oSection:Cell( "FT_CLASFIS"):SetValue( (cAliasTMP)->FT_CLASFIS                                                                                     ) //--CST ICMS
         oSection:Cell( "FT_CTIPI"  ):SetValue( (cAliasTMP)->FT_CTIPI                                                                                       ) //--CST IPI
         oSection:Cell( "FT_CSTPIS" ):SetValue( (cAliasTMP)->FT_CSTPIS                                                                                      ) //--CST PIS
         oSection:Cell( "FT_CSTCOF" ):SetValue( (cAliasTMP)->FT_CSTCOF                                                                                      ) //--CST COFINS
         oSection:Cell( "F4_ICM"    ):SetValue( (cAliasTMP)->F4_ICM                                                                                         ) //--Calcula ICMS
         oSection:Cell( "F4_CREDICM"):SetValue( (cAliasTMP)->F4_CREDICM                                                                                     ) //--Credita ICMS
         oSection:Cell( "F4_IPI"    ):SetValue( (cAliasTMP)->F4_IPI                                                                                         ) //--Calcula IPI
         oSection:Cell( "F4_CREDIPI"):SetValue( (cAliasTMP)->F4_CREDIPI                                                                                     ) //--Credita IPI
         oSection:Cell( "D1_DOC"    ):SetValue( (cAliasTMP)->D1_DOC                                                                                         ) //--Nota Fiscal
         oSection:Cell( "NfPref"    ):SetValue( IIF( !AllTrim( (cAliasTMP)->F1_ESPECIE ) $ "RPS|NFS", (cAliasTMP)->D1_DOC, "")                                  ) //--Nf. Prefeitura
         oSection:Cell( "D1_SERIE"  ):SetValue( (cAliasTMP)->D1_SERIE                                                                                       ) //--Série
         oSection:Cell( "F1_ESPECIE"):SetValue( (cAliasTMP)->F1_ESPECIE                                                                                     ) //--Espécie
         oSection:Cell( "ModNot"    ):SetValue( AModNot( (cAliasTMP)->F1_ESPECIE )                                                                          ) //--Modelo
         oSection:Cell( "D1_DTDIGIT"):SetValue( IIF( Empty( SToD( (cAliasTMP)->D1_DTDIGIT ) ), "", SToD( (cAliasTMP)->D1_DTDIGIT ) )                        ) //--Dt. de Entrada
         oSection:Cell( "D1_EMISSAO"):SetValue( IIF( Empty( SToD( (cAliasTMP)->D1_EMISSAO ) ), "", SToD( (cAliasTMP)->D1_EMISSAO ) )                        ) //--Dt. de Emissão
         oSection:Cell( "D1_FORNECE"):SetValue( (cAliasTMP)->D1_FORNECE                                                                                     ) //--Fornecedor\Cliente
         oSection:Cell( "GRP_TRIB"  ):SetValue( cGRPTRIB                                                                                                    )
         oSection:Cell( "B1_GRTRIB" ):SetValue( AllTrim( (cAliasTMP)->B1_GRTRIB  )                                                                          )  //--Grp Tribut                                                                                      
         oSection:Cell( "D1_LOJA"   ):SetValue( (cAliasTMP)->D1_LOJA                                                                                        ) //--Loja
         oSection:Cell( "CliFor"    ):SetValue( cCliFor                                                                                                     ) //--Nome
         oSection:Cell( "Chassi"    ):SetValue( IIF( (cAliasTMP)->F1_TIPO $ "B|D" , cCodChassi ,AllTrim( (cAliasTMP)->D1_CHASSI ) )                         ) //--Chassi
         oSection:Cell( "D1_COD"    ):SetValue( (cAliasTMP)->D1_COD                                                                                         ) //--Cód.Produto
         oSection:Cell( "B1_DESC"   ):SetValue( Substr( (cAliasTMP)->B1_DESC ,01 ,15 )                                                                      ) //--Descrição do Produto
         oSection:Cell( "DescrCient"):SetValue( AllTrim( Posicione("SB5",1,xFilial("SB5")+(cAliasTMP)->D1_COD,"B5_CEME") )                                  ) //--Descrição Científico
         oSection:Cell( "B1_XDESCL1"):SetValue( AllTrim( (cAliasTMP)->B1_XDESCL1 )                                                                          ) //--Descrição Longa
         oSection:Cell( "D1_UM"     ):SetValue( AllTrim( (cAliasTMP)->D1_UM )                                                                               ) //--Un Medida
         oSection:Cell( "D1_QUANT"  ):SetValue( (cAliasTMP)->D1_QUANT                                                                                       ) //--Quant.
         oSection:Cell( "D1_VUNIT"  ):SetValue( (cAliasTMP)->D1_VUNIT                                                                                       ) //--Valor Unit. Item
         //oSection:Cell( "F1_DESCONT"):SetValue( (cAliasTMP)->F1_DESCONT                                                                                     ) //--Desconto Item
         oSection:Cell( "FT_DESCONT"):SetValue( (cAliasTMP)->FT_DESCONT                                                                                     ) //--Desconto Item
         oSection:Cell( "D1_VALFRE" ):SetValue( (cAliasTMP)->D1_VALFRE                                                                                      ) //--Frete
         oSection:Cell( "D1_DESPESA"):SetValue( (cAliasTMP)->D1_DESPESA                                                                                     ) //--Despesas Acessorias
         oSection:Cell( "D1_SEGURO" ):SetValue( (cAliasTMP)->D1_SEGURO                                                                                      ) //--Seguro
         oSection:Cell( "D1_VALACRS"):SetValue( (cAliasTMP)->D1_VALACRS                                                                                     ) //--Acrescimo
         oSection:Cell( "D1_CUSTO"  ):SetValue( (cAliasTMP)->D1_CUSTO                                                                                       ) //--Custo
         oSection:Cell( "FT_ICMSCOM"):SetValue( (cAliasTMP)->FT_ICMSCOM                                                                                     ) //--Valor do Dif. de Aliq.
         oSection:Cell( "YD_PER_II" ):SetValue( (cAliasTMP)->YD_PER_II                                                                                      ) //--Aliq. II
         oSection:Cell( "D1_II"     ):SetValue( (cAliasTMP)->D1_II                                                                                          ) //--Valor II
         oSection:Cell( "D1_CONHEC" ):SetValue( (cAliasTMP)->D1_CONHEC                                                                                      ) //--Num. Conhecimento
         oSection:Cell( "W6_DI_NUM" ):SetValue( (cAliasTMP)->W6_DI_NUM                                                                                      ) //--Num. DI
         oSection:Cell( "W6_DTREG_D"):SetValue( IIF( Empty( SToD( (cAliasTMP)->W6_DTREG_D ) ), "", SToD( (cAliasTMP)->W6_DTREG_D ) )                        ) //--Data DI
         oSection:Cell( "D1_CONTA"  ):SetValue( (cAliasTMP)->D1_CONTA                                                                                       ) //--Conta Contábil
         oSection:Cell( "CT1_DESC01"):SetValue( AllTrim( Posicione("CT1",1,xFilial("CT1")+(cAliasTMP)->D1_CONTA,"CT1_DESC01") )                             ) //--Desc.Conta Contábil
         oSection:Cell( "D1_FILIAL" ):SetValue( AllTrim( (cAliasTMP)->D1_FILIAL )                                                                           ) //--Empresa
         oSection:Cell( "Situacao"  ):SetValue( cSituacao                                                                                                   ) //--Situação
         oSection:Cell( "TpNF"      ):SetValue( cTpNF                                                                                                       ) //--Tipo Nota Fiscal
         oSection:Cell( "FT_FORMUL" ):SetValue( (cAliasTMP)->FT_FORMUL                                                                                      ) //--Formulario
         oSection:Cell( "FT_CHVNFE" ):SetValue( (cAliasTMP)->FT_CHVNFE                                                                                      ) //--Chave Nota Fiscal
         oSection:Cell( "D1_NFORI"  ):SetValue( AllTrim( (cAliasTMP)->D1_NFORI ) + " - " + AllTrim( (cAliasTMP)->D1_SERIORI )                               ) //--Nota Fiscal Origem
         oSection:Cell( "DescTipo"  ):SetValue( cDescTipo                                                                                                   ) //--Tipo Cli\For
         oSection:Cell( "TpCliFor"  ):SetValue( cTpCliFor                                                                                                   ) //--Cli\For
         oSection:Cell( "X5_DESCRI" ):SetValue( AllTrim(Posicione("SX5",1, xFilial("SX5")+"12"+ cEstCli ,"X5_DESCRI"))                                      ) //--Estado
         oSection:Cell( "CC2_MUN"   ):SetValue( AllTrim(Posicione("CC2",1, xFilial("CC2")+ cEstCli +PadR( cCodMun ,TamSx3("CC2_CODMUN")[1]) , "CC2_MUN"))   ) //--Município
         oSection:Cell( "B1_CEST"   ):SetValue( AllTrim( (cAliasTMP)->B1_CEST )                                                                             ) //--CEST
         oSection:Cell( "DesMod"    ):SetValue( AllTrim( cDesMod )                                                                                          ) //--Descr. Modelo Veículo
         oSection:Cell( "ComVei"    ):SetValue( AllTrim( cComVei )                                                                                          ) //--Combustível Veículo
         oSection:Cell( "F4_TEXTO"  ):SetValue( AllTrim( (cAliasTMP)->F4_TEXTO )                                                                            ) //--Descrição CFOP
         oSection:Cell( "F1_CODNFE" ):SetValue( (cAliasTMP)->F1_CODNFE                                                                                      ) //--Cód.Verificação
         oSection:Cell( "FT_BASEIRR"):SetValue( (cAliasTMP)->FT_BASEIRR                                                                                     ) //--Base Irrf Retenção
         oSection:Cell( "FT_ALIQIRR"):SetValue( (cAliasTMP)->FT_ALIQIRR                                                                                     ) //--Aliq. Irrf Retenção
         oSection:Cell( "FT_VALIRR" ):SetValue( (cAliasTMP)->FT_VALIRR                                                                                      ) //--Irrf Retenção
         oSection:Cell( "FT_BASEINS"):SetValue( (cAliasTMP)->FT_BASEINS                                                                                     ) //--Base Inss
         oSection:Cell( "FT_ALIQINS"):SetValue( (cAliasTMP)->FT_ALIQINS                                                                                     ) //--Aliq. Inss
         oSection:Cell( "D1_ABATINS"):SetValue( (cAliasTMP)->D1_ABATINS                                                                                     ) //--Inss Recolhido
         oSection:Cell( "FT_VALINS" ):SetValue( (cAliasTMP)->FT_VALINS                                                                                      ) //--Valor Inss
         oSection:Cell( "D1_BASEISS"):SetValue( (cAliasTMP)->D1_BASEISS                                                                                     ) //--Base Iss
         oSection:Cell( "D1_ALIQISS"):SetValue( (cAliasTMP)->D1_ALIQISS                                                                                     ) //--Aliq. Iss
         oSection:Cell( "D1_ABATISS"):SetValue( (cAliasTMP)->D1_ABATISS                                                                                     ) //--Iss Serviços
         oSection:Cell( "D1_ABATMAT"):SetValue( (cAliasTMP)->D1_ABATMAT                                                                                     ) //--Iss Materiais
//         oSection:Cell( "D1_VALISS" ):SetValue( (cAliasTMP)->D1_VALISS                                                                                      ) //--Valor Iss
         oSection:Cell( "E2_VALOR"  ):SetValue( nValISS                                                                                                     ) //--ISS
         oSection:Cell( "D1_AVLINSS"):SetValue( (cAliasTMP)->D1_AVLINSS                                                                                     ) //--Inss Serviços
         oSection:Cell( "FT_BASECSL"):SetValue( (cAliasTMP)->FT_BASECSL                                                                                     ) //--Base Csll
         oSection:Cell( "FT_ALIQCSL"):SetValue( (cAliasTMP)->FT_ALIQCSL                                                                                     ) //--Aliq. Csll
         oSection:Cell( "FT_VALCSL" ):SetValue( (cAliasTMP)->FT_VALCSL                                                                                      ) //--Valor Csll
         oSection:Cell( "FT_BRETPIS"):SetValue( (cAliasTMP)->FT_BRETPIS                                                                                     ) //--Base Pis Retenção
         oSection:Cell( "FT_ARETPIS"):SetValue( (cAliasTMP)->FT_ARETPIS                                                                                     ) //--Aliq. Pis Retenção
         oSection:Cell( "FT_VRETPIS"):SetValue( (cAliasTMP)->FT_VRETPIS                                                                                     ) //--Valor Pis Retenção
         oSection:Cell( "FT_BRETCOF"):SetValue( (cAliasTMP)->FT_BRETCOF                                                                                     ) //--Base Cofins Retenção
         oSection:Cell( "FT_ARETCOF"):SetValue( (cAliasTMP)->FT_ARETCOF                                                                                     ) //--Aliq. Cofins Retenção
         oSection:Cell( "FT_VRETCOF"):SetValue( (cAliasTMP)->FT_VRETCOF                                                                                     ) //--Valor Cofins Retenção
         oSection:Cell( "F1_MENNOTA"):SetValue( (cAliasTMP)->F1_MENNOTA                                                                                     ) //--Msgn Nota Fiscal
         oSection:Cell( "LogInc"    ):SetValue( cLogInc                                                                                                     ) //--Log. de Inclusão
         oSection:Cell( "LogAlt"    ):SetValue( cLogAlt                                                                                                     ) //--Log. de Alteração
         oSection:Cell( "DtLogAlt"  ):SetValue( cDtLogAlt                                                                                                   ) //--Dt. Log. de Alteração
         oSection:Cell( "C7_NUM"    ):SetValue( (cAliasTMP)->C7_NUM                                                                                         ) //--Num. Pedido Compra
         oSection:Cell( "CodNatur"  ):SetValue( cCodNatur                                                                                                   ) //--Natureza Financeira
         oSection:Cell( "D1_TNATREC"):SetValue( (cAliasTMP)->D1_TNATREC                                                                                     ) //--Tab. Nat. Receita
         oSection:Cell( "D1_ITEMCTA"):SetValue( (cAliasTMP)->D1_ITEMCTA                                                                                     ) //--Item Contábil
         oSection:Cell( "D1_CC"     ):SetValue( (cAliasTMP)->D1_CC                                                                                          ) //--Centro de Custos
         oSection:Cell( "CTT_XTPROC"):SetValue( (cAliasTMP)->CTT_XTPROC                                                                                     ) //--Tipo de Processo do Centro de Custos
         oSection:Cell( "F3_ISENICM"):SetValue( (cAliasTMP)->F3_ISENICM                                                                                     ) //--ICMS Isento
         oSection:Cell( "F3_OUTRICM"):SetValue( (cAliasTMP)->F3_OUTRICM                                                                                     ) //--ICMS Outros
         oSection:Cell( "F3_ISENIPI"):SetValue( (cAliasTMP)->F3_ISENIPI                                                                                     ) //--IPI Isento
         oSection:Cell( "F3_OUTRIPI"):SetValue( (cAliasTMP)->F3_OUTRIPI                                                                                     ) //--IPI Outros
         oSection:Cell( "D1_PESO"   ):SetValue( (cAliasTMP)->D1_PESO                                                                                        ) //--Peso Total
         oSection:Cell( "FT_CODBCC" ):SetValue( (cAliasTMP)->FT_CODBCC                                                                                      ) //--Natureza Base de Calculo
         oSection:Cell( "FT_INDNTFR"):SetValue( (cAliasTMP)->FT_INDNTFR                                                                                     ) //--Natureza Frete
         oSection:Cell( "F1_UFORITR"):SetValue( (cAliasTMP)->F1_UFORITR                                                                                     ) //--UF Origem do Transporte
         oSection:Cell( "F1_MUORITR"):SetValue( (cAliasTMP)->F1_MUORITR                                                                                     ) //--Mun. Orig. do Transporte
         oSection:Cell( "F1_UFDESTR"):SetValue( (cAliasTMP)->F1_UFDESTR                                                                                     ) //--UF Destino do Transporte
         oSection:Cell( "F1_MUDESTR"):SetValue( (cAliasTMP)->F1_MUDESTR                                                                                     ) //--Mun. Dest. do Transporte	
         oSection:Cell( "F4_DUPLIC" ):SetValue( Alltrim( (cAliasTMP)->F4_DUPLIC )                                                                           ) //--Gera Duplicata
         oSection:Cell( "W9_TX_FOB" ):SetValue( (cAliasTMP)->W9_TX_FOB                                                                                      ) //-- Taxa Cambial'
         oSection:Cell( "SFT.R_E_C_N_O_" ):SetValue( Alltrim( STR((cAliasTMP)->SFTREC) )                                                                    )
         oSection:Cell("V_OPER"):SetValue((cDescGrp)                                                                       )
         oSection:PrintLine()	

	    (cAliasTMP)->(dbSkip() )
	
	EndDo               
	oSection:Finish()	           

Return

//--------------------------
Static Function ZTmpRadio1()
//--------------------------

    Local cQuery    	:= ""

    If MV_PAR24 == 1
	  zSelNfs3()
    EndIf	
    
	If Select( cAliasTMP ) > 0
		(cAliasTMP)->(DbCloseArea())
	EndIf

	cQuery += " SELECT 	SD1.D1_FILIAL , SD1.D1_COD    , SD1.D1_DOC    , SD1.D1_SERIE  , SD1.D1_TES   , SD1.D1_CF     , SD1.D1_FORNECE, SD1.D1_LOJA  , SD1.D1_EMISSAO, SD1.D1_DTDIGIT, "	+ CRLF
	cQuery += "         SD1.D1_ITEM   , SF4.F4_FINALID, SF4.F4_TEXTO  , SFT.FT_CTIPI  , SFT.FT_CSTPIS, SFT.FT_CSTCOF , SF4.F4_ICM    , SF4.F4_IPI   , SF4.F4_CREDICM, SF4.F4_CREDIPI, SF4.F4_DUPLIC, " + CRLF
	cQuery += "	        SB1.B1_DESC   , SB1.B1_XDESCL1, SB1.B1_GRUPO  , SB1.B1_POSIPI , SB1.B1_CEST  , SB1.B1_ORIGEM , SB1.B1_EX_NCM , SB1.B1_EX_NBM, SB1.B1_GRTRIB,  B1_XGPBEM, " + CRLF
	cQuery += "	        SF1.F1_ESPECIE, SF1.F1_CODNFE , SF1.F1_MENNOTA, SF1.F1_DOC    , SF1.F1_SERIE , SF1.F1_STATUS , SF1.F1_TIPO   , SF1.F1_TIPIMP, " + CRLF
	cQuery += "         SFT.FT_CHVNFE , SFT.FT_VALCONT, SFT.FT_DESCONT, SD1.D1_CONTA  , SD1.D1_ITEMCTA, SD1.D1_CC    , SD1.D1_NFORI , SD1.D1_SERIORI, SD1.D1_VUNIT  , SD1.D1_TOTAL , " + CRLF
	cQuery += "         CASE " + CRLF
    cQuery += "             WHEN SF1.F1_DESCONT > 0 THEN " + CRLF
    cQuery += "                 ROUND(((SD1.D1_TOTAL / SF1.F1_DESCONT) * SF1.F1_DESCONT),2)" + CRLF
    cQuery += "             WHEN SF1.F1_DESCONT = 0 THEN " + CRLF
    cQuery += "                 SF1.F1_DESCONT "           + CRLF
    cQuery += "         END AS F1_DESCONT , CTT.CTT_XTPROC, "  + CRLF
    cQuery += "         SFT.FT_CLASFIS, SFT.FT_BASERET, SFT.FT_ICMSRET, SD1.D1_DESCZFP, SD1.D1_DESCZFC," + CRLF
    cQuery += "         SF1.F1_UFORITR, SF1.F1_MUORITR, SF1.F1_UFDESTR, SF1.F1_MUDESTR, " + CRLF
	cQuery += "         SFT.FT_BASEICM, SFT.FT_ALIQICM, SFT.FT_VALICM , SFT.FT_BRETPIS, SFT.FT_ARETPIS, SFT.FT_VRETPIS, SFT.FT_BRETCOF, SFT.FT_ARETCOF, SFT.FT_VRETCOF, " + CRLF
	cQuery += "         SFT.FT_BASEIPI, SFT.FT_ALIQIPI, SFT.FT_VALIPI , SF1.F1_ISS, " + CRLF
	cQuery += "         SD1.D1_BASIMP6, SD1.D1_ALQIMP6, SD1.D1_VALIMP6, SD1.D1_BASIMP5, SD1.D1_ALQIMP5, SD1.D1_VALIMP5, " + CRLF
	cQuery += "         SFT.FT_BASEPIS, SFT.FT_ALIQPIS, SFT.FT_VALPIS , SFT.FT_ALIQPS3, SFT.FT_VALPS3 , " + CRLF
	cQuery += "         SFT.FT_BASECOF, SFT.FT_ALIQCOF, SFT.FT_VALCOF , SFT.FT_DIFAL  , SFT.FT_BASECF3, SFT.FT_ALIQCF3, SFT.FT_VALCF3 , SFT.FT_BASEPS3, " + CRLF
	cQuery += "         SFT.FT_BASEIRR, SFT.FT_ALIQIRR, SFT.FT_VALIRR , SF3.F3_OUTRIPI, SF3.F3_ISENIPI, SF3.F3_OUTRICM, SF3.F3_ISENICM, " + CRLF
	cQuery += "         SFT.FT_BASECSL, SFT.FT_ALIQCSL, SFT.FT_VALCSL , SD1.D1_UM     , SD1.D1_QUANT  , SD1.D1_CHASSI , " + CRLF
	cQuery += "         SFT.FT_BASEINS, SFT.FT_ALIQINS, SD1.D1_ABATINS, SD1.D1_AVLINSS, SFT.FT_VALINS , SC7.C7_NUM    , SC7.C7_OPER   , C7_XREQUIS    , " + CRLF
	cQuery += "         SD1.D1_BASEISS, SD1.D1_ALIQISS, SD1.D1_ABATISS, SD1.D1_ABATMAT, SD1.D1_VALISS , SFT.FT_CODBCC , SFT.FT_INDNTFR, SFT.FT_FORMUL , " + CRLF
	cQuery += "         SD1.D1_VALFRE , SD1.D1_DESPESA, SD1.D1_CUSTO  , SD1.D1_SEGURO , SD1.D1_VALACRS, SD1.D1_II     , SFT.FT_ICMSCOM, SD1.D1_TNATREC, SD1.D1_CONHEC, " + CRLF
	cQuery += "         SD1.D1_PESO   , SFT.FT_MVALPIS, SFT.FT_MVALCOF, SW6.W6_DTREG_D, SW6.W6_DI_NUM , SFT.R_E_C_N_O_ SFTREC, " + CRLF
	cQuery += "        ( Select SYD.YD_PER_II from " + RetSqlName("SYD") + " SYD " + CRLF
 	cQuery += "	          where SYD.YD_FILIAL  = '" +  FWxFilial('SYD') + "' " + CRLF
	cQuery += "	        	AND SYD.YD_TEC     = SB1.B1_POSIPI " + CRLF
	cQuery += "	        	AND SYD.YD_EX_NCM  = SB1.B1_EX_NCM " + CRLF
	cQuery += "	        	AND SYD.YD_EX_NBM  = SB1.B1_EX_NBM " + CRLF
    cQuery += "	        	AND SYD.D_E_L_E_T_ = ' ' " + CRLF
    cQuery += "	        	AND     ROWNUM     = 1 " + CRLF
    cQuery += "	        	) as YD_PER_II,  " + CRLF
    cQuery += "         VRK.VRK_OPCION, SW9.W9_TX_FOB " + CRLF
	cQuery += " FROM " + RetSQLName('SD1') + " SD1 "																				+ CRLF
	cQuery += " INNER JOIN " + RetSQLName('SF1') + " SF1 "			 																+ CRLF
	cQuery += " 	ON  SF1.F1_FILIAL  = '" + FWxFilial('SF1') + "' "																+ CRLF	
	cQuery += " 	AND SF1.F1_DOC     = SD1.D1_DOC " 																				+ CRLF
	cQuery += " 	AND SF1.F1_SERIE   = SD1.D1_SERIE " 																			+ CRLF
	cQuery += " 	AND SF1.F1_FORNECE = SD1.D1_FORNECE " 																			+ CRLF
	cQuery += " 	AND SF1.F1_LOJA    = SD1.D1_LOJA " 																				+ CRLF
	cQuery += " 	AND SF1.D_E_L_E_T_ = ' ' " 																						+ CRLF	
	//cQuery += " INNER JOIN " + RetSQLName('SE2') + " SE2 "                                                                          + CRLF
	//cQuery += " 	ON Substr(SE2.E2_FILIAL,1,6) = Substr(D1.D1_FILIAL,1,6) "                                                       + CRLF
	//cQuery += " 	AND SE2.E2_NUM               = D1.D1_DOC                "                                                       + CRLF
	//cQuery += " 	AND SE2.E2_TIPO              = 'ISS'                    "                                                       + CRLF
	//cQuery += " 	AND SE2.D_E_L_E_T_           = ' '                      "                                                       + CRLF
	cQuery += " LEFT JOIN " + RetSQLName("CTT") + " CTT "                                                                           + CRLF
	cQuery += " 	ON CTT.CTT_FILIAL  = '" + FWxFilial('CTT') + "'  "	                                                            + CRLF
	cQuery += " 	AND CTT.CTT_CUSTO            = SD1.D1_CC                 "                                                      + CRLF            
	cQuery += " 	AND CTT.D_E_L_E_T_          = ' '                       "                                                       + CRLF
	cQuery += " LEFT JOIN " + RetSQLName("SB1") + " SB1  " 																		    + CRLF
	cQuery += " 	ON  SB1.B1_FILIAL  = '" + FWxFilial('SB1') + "'  "															    + CRLF
	cQuery += "		AND SB1.B1_COD     = SD1.D1_COD  "	 																			+ CRLF
	cQuery += "     AND SB1.D_E_L_E_T_ = ' '   " 																					+ CRLF
	cQuery += " LEFT JOIN " + RetSQLName("SF4") + " SF4 " 																			+ CRLF
	cQuery += " 	ON  SF4.F4_FILIAL  = '" + FWxFilial('SF4') + "'  "															    + CRLF
	cQuery += "		AND SF4.F4_CODIGO  = SD1.D1_TES  "	 																			+ CRLF
	cQuery += "     AND SF4.D_E_L_E_T_ = ' '   " 																					+ CRLF
	cQuery += " LEFT JOIN " + RetSQLName("SW6") + " SW6  " 																			+ CRLF
	cQuery += " 	ON  SW6.W6_FILIAL  = '" + FWxFilial('SW6') + "' "																    + CRLF
	cQuery += "		AND SW6.W6_HAWB    = SD1.D1_CONHEC  "	 																			+ CRLF
	cQuery += "     AND SW6.D_E_L_E_T_ = ' '   " 																					+ CRLF
    cQuery += " LEFT JOIN " + RetSQLName("SW9") + " SW9  " 																			+ CRLF
	cQuery += " 	ON  SW9.W9_FILIAL  = '" + FWxFilial('SW9') + "' "																	+ CRLF
	cQuery += "		AND SW9.W9_HAWB    = SD1.D1_CONHEC  "	 																			+ CRLF
	cQuery += "     AND SW9.D_E_L_E_T_ = ' '   " 																					+ CRLF
	cQuery += " LEFT JOIN " + RetSQLName("VVF") + " VVF "																			+ CRLF
	cQuery += "		ON  VVF.VVF_FILIAL = '" + FWxFilial('VVF') + "' "															    + CRLF
	cQuery += " 	AND VVF.VVF_NUMNFI = SF1.F1_DOC "																				+ CRLF
	cQuery += " 	AND VVF.VVF_SERNFI = SF1.F1_SERIE " 																			+ CRLF
	cQuery += " 	AND VVF.VVF_CODFOR = SF1.F1_FORNECE " 																			+ CRLF
	cQuery += " 	AND VVF.VVF_LOJA   = SF1.F1_LOJA " 																				+ CRLF
	cQuery += " 	AND VVF.D_E_L_E_T_ = ' ' "																	 					+ CRLF
	cQuery += " LEFT JOIN " + RetSQLName("SC7") + " SC7 "																			+ CRLF
	cQuery += " 	ON  SC7.C7_FILIAL  = '" + FWxFilial('SC7') + "' "																    + CRLF
	cQuery += "		AND SC7.C7_NUM     = SD1.D1_PEDIDO "																				+ CRLF
	cQuery += "		AND SC7.C7_ITEM    = SD1.D1_ITEMPC "												 								+ CRLF
	cQuery += "		AND SC7.D_E_L_E_T_ = ' ' "																						+ CRLF
	cQuery += " LEFT JOIN " + RetSQLName("VRK") + " VRK "																			+ CRLF
	cQuery += " 	ON  VRK.VRK_FILIAL = '" + FWxFilial('VRK') + "' "  															    + CRLF
	cQuery += "		AND VRK.VRK_PEDIDO = SD1.D1_PEDIDO	"																			+ CRLF
    cQuery += "     AND VRK.VRK_ITEPED = SD1.D1_ITEMPC	"																			+ CRLF
	cQuery += "     AND VRK.D_E_L_E_T_ = ' '   " 																					+ CRLF
	cQuery += " INNER JOIN " + RetSQLName("SFT") + " SFT " 																			+ CRLF
	cQuery += "		ON  SFT.FT_FILIAL  = '" + FWxFilial('SFT') + "' "																    + CRLF
	cQuery += "		AND SFT.FT_TIPOMOV = 'E' "																						+ CRLF
	cQuery += "		AND SFT.FT_SERIE   = SD1.D1_SERIE "																				+ CRLF
	cQuery += " 	AND SFT.FT_NFISCAL = SD1.D1_DOC "																				+ CRLF
	cQuery += "		AND SFT.FT_CLIEFOR = SD1.D1_FORNECE " 																			+ CRLF
	cQuery += "		AND SFT.FT_LOJA    = SD1.D1_LOJA " 																				+ CRLF
	cQuery += "		AND SFT.FT_ITEM    = SD1.D1_ITEM " 																				+ CRLF
	cQuery += "		AND SFT.FT_PRODUTO = SD1.D1_COD " 																				+ CRLF	
	cQuery += "		AND SFT.D_E_L_E_T_ = ' ' "																						+ CRLF
	cQuery += " INNER JOIN " + RetSQLName("SF3") + " SF3 " 																			+ CRLF
	cQuery += "		ON  SF3.F3_FILIAL  = '" + FWxFilial('SF3') + "' "																    + CRLF
	cQuery += "		AND SF3.F3_SERIE   = SFT.FT_SERIE "																				+ CRLF
	cQuery += "		AND SF3.F3_NFISCAL = SFT.FT_NFISCAL "																			+ CRLF
	cQuery += " 	AND SF3.F3_CLIEFOR = SFT.FT_CLIEFOR "																			+ CRLF
	cQuery += "		AND SF3.F3_LOJA    = SFT.FT_LOJA " 																				+ CRLF
	cQuery += "		AND SF3.F3_IDENTFT = SFT.FT_IDENTF3 " 																			+ CRLF
	cQuery += "		AND SF3.D_E_L_E_T_ = ' ' "																						+ CRLF
	cQuery += " WHERE   "
    cQuery += " SD1.D_E_L_E_T_ = ' ' "	 																					+ CRLF
    cQuery += fMkSQLBt("SD1.D1_FILIAL" , MV_PAR01      , MV_PAR02      ) //SD1.D1_FILIAL  BETWEEN '" +       MV_PAR01   + "' AND '" +       MV_PAR02   + "' " 											+ CRLF
	cQuery += fMkSQLBt("SD1.D1_DOC"    , MV_PAR05      , MV_PAR06      ) //" 	AND SD1.D1_DOC     BETWEEN '" +       MV_PAR05   + "' AND '" +       MV_PAR06   + "' " 												+ CRLF
	cQuery += fMkSQLBt("SD1.D1_SERIE"  , MV_PAR07      , MV_PAR08      ) //" 	AND SD1.D1_SERIE   BETWEEN '" +       MV_PAR07   + "' AND '" +       MV_PAR08   + "' " 											+ CRLF
	cQuery += fMkSQLBt("SD1.D1_FORNECE", MV_PAR09      , MV_PAR10      ) //" 	AND SD1.D1_FORNECE BETWEEN '" +       MV_PAR09   + "' AND '" +       MV_PAR10   + "' " 											+ CRLF
	cQuery += fMkSQLBt("SD1.D1_DTDIGIT", DToS(MV_PAR11), DToS(MV_PAR12)) //" 	AND SD1.D1_DTDIGIT BETWEEN '" + DToS( MV_PAR11 ) + "' AND '" + DToS( MV_PAR12 ) + "' " 							+ CRLF
	cQuery += fMkSQLBt("SD1.D1_EMISSAO", DToS(MV_PAR13), DToS(MV_PAR14)) //" 	AND SD1.D1_EMISSAO BETWEEN '" + DToS( MV_PAR13 ) + "' AND '" + DToS( MV_PAR14 ) + "' " 							+ CRLF
	cQuery += fMkSQLBt("SD1.D1_COD"    , MV_PAR15      , MV_PAR16      ) //" 	AND SD1.D1_COD     BETWEEN '" +       MV_PAR15   + "' AND '" +       MV_PAR16   + "' " 												+ CRLF
	cQuery += fMkSQLBt("SF1.F1_ESPECIE", MV_PAR03      , MV_PAR04      ) //" 	AND SF1.F1_ESPECIE BETWEEN '" +MV_PAR03+ "' AND '" +MV_PAR04+ "' " 												+ CRLF
	

	If !Empty( MV_PAR17 )
		cQuery += " 	AND SD1.D1_TES = '" + MV_PAR17 + "' " 																		+ CRLF
	EndIf

	If !Empty( MV_PAR18 )
		cQuery += " 	AND SD1.D1_CF = '" + MV_PAR18 + "' " 																		+ CRLF
	EndIf  

	If !Empty(MV_PAR19)
		cQuery += " 	AND SF1.F1_EST = '" + MV_PAR19 + "' "																		+ CRLF
	EndIf 

	If !Empty( MV_PAR20 )
		cQuery += " 	AND SB1.B1_GRUPO = '" + MV_PAR20 + "' "																		+ CRLF
	EndIf

	If !Empty( MV_PAR21 )
		cQuery += " 	AND SB1.B1_POSIPI = '" + MV_PAR21 + "' "																	+ CRLF
	EndIf

    If !Empty( __cSelNfs )
		cQuery += " AND SD1.D1_DOC IN " + FormatIn(__cSelNfs, ";")   	+ CRLF
    Else
    	cQuery += fMkSQLBt("SD1.D1_DOC", MV_PAR05, MV_PAR06)//" 	AND SD1.D1_DOC     BETWEEN '" +       MV_PAR05   + "' AND '" +       MV_PAR06   + "' " 												
	EndIf

    cQuery += fMkSQLBt("SD1.D1_CHASSI", MV_PAR22, MV_PAR23)//" 	AND SD1.D1_CHASSI BETWEEN '" + MV_PAR22 + "' AND '" + MV_PAR23 + "' " 
    
	cQuery += " GROUP BY 	SD1.D1_FILIAL , SD1.D1_COD    , SD1.D1_DOC    , SD1.D1_SERIE  , SD1.D1_TES    , SD1.D1_CF     , SD1.D1_FORNECE, SD1.D1_LOJA   , " + CRLF
	cQuery += "             SD1.D1_EMISSAO, SD1.D1_DTDIGIT, SD1.D1_CONTA  , SD1.D1_ITEMCTA, SD1.D1_NFORI  , SD1.D1_SERIORI, SD1.D1_VUNIT  , SD1.D1_TOTAL  , " + CRLF
	cQuery += "             SD1.D1_BASIMP6, SD1.D1_ALQIMP6, SD1.D1_VALIMP6, SD1.D1_UM     , SD1.D1_QUANT  , SD1.D1_CHASSI , SD1.D1_DESCZFP, SD1.D1_DESCZFC, " + CRLF
	cQuery += "             SD1.D1_BASIMP5, SD1.D1_ALQIMP5, SD1.D1_VALIMP5, SD1.D1_PESO   , SD1.D1_ABATINS, SD1.D1_AVLINSS, SD1.D1_ITEM   , SD1.D1_SEGURO , " + CRLF
	cQuery += "             SD1.D1_BASEISS, SD1.D1_ALIQISS, SD1.D1_ABATISS, SD1.D1_ABATMAT, SD1.D1_VALISS , SFT.FT_CODBCC , SFT.FT_INDNTFR, SD1.D1_CONHEC , " + CRLF
	cQuery += "             SD1.D1_VALFRE , SD1.D1_DESPESA, SD1.D1_CUSTO  , SD1.D1_VALACRS, SD1.D1_II     , SD1.D1_TNATREC, SD1.D1_CC     , " + CRLF
    cQuery += "	            SF1.F1_ESPECIE, SF1.F1_CODNFE , SF1.F1_MENNOTA, SF1.F1_DOC    , SF1.F1_SERIE  , SF1.F1_STATUS , SF1.F1_TIPO   , SF1.F1_TIPIMP , " + CRLF
    cQuery += "             SF1.F1_UFORITR, SF1.F1_MUORITR, SF1.F1_UFDESTR, SF1.F1_MUDESTR,  SF1.F1_ISS   , " + CRLF
    cQuery += "             CASE "  + CRLF
    cQuery += "                 WHEN SF1.F1_DESCONT > 0 THEN "  + CRLF
    cQuery += "                     ROUND(((SD1.D1_TOTAL / SF1.F1_DESCONT) * SF1.F1_DESCONT),2)"  + CRLF
    cQuery += "                 WHEN SF1.F1_DESCONT = 0 THEN "  + CRLF
    cQuery += "                     SF1.F1_DESCONT "  + CRLF
    cQuery += "             END,  "  + CRLF
    cQuery += "             CTT.CTT_XTPROC , "        + CRLF
    cQuery += "             SF3.F3_OUTRIPI, SF3.F3_ISENIPI, SF3.F3_OUTRICM, SF3.F3_ISENICM, "
    cQuery += "             SFT.FT_CLASFIS, SFT.FT_BASERET, SFT.FT_ICMSRET, SFT.FT_VRETPIS, SFT.FT_BRETCOF, SFT.FT_CHVNFE , SFT.FT_FORMUL , SFT.FT_MVALPIS , " + CRLF
	cQuery += "             SFT.FT_BASEICM, SFT.FT_ALIQICM, SFT.FT_VALICM , SFT.FT_BRETPIS, SFT.FT_ARETPIS, SFT.FT_ARETCOF, SFT.FT_VRETCOF, SFT.FT_DESCONT , " + CRLF
	cQuery += "             SFT.FT_BASEIPI, SFT.FT_ALIQIPI, SFT.FT_VALIPI , SFT.FT_CTIPI  , SFT.FT_CSTPIS , SFT.FT_CSTCOF , SFT.FT_VALINS , SFT.FT_VALCONT , " + CRLF
	cQuery += "             SFT.FT_BASEPIS, SFT.FT_ALIQPIS, SFT.FT_VALPIS , SFT.FT_ALIQPS3, SFT.FT_VALPS3 , SFT.FT_ICMSCOM, SFT.FT_MVALCOF, SFT.FT_ALIQINS , " + CRLF
	cQuery += "             SFT.FT_BASECOF, SFT.FT_ALIQCOF, SFT.FT_VALCOF , SFT.FT_DIFAL  , SFT.FT_BASECF3, SFT.FT_ALIQCF3, SFT.FT_VALCF3 , SFT.FT_BASEPS3 , " + CRLF
	cQuery += "             SFT.FT_BASEIRR, SFT.FT_ALIQIRR, SFT.FT_VALIRR , SFT.FT_BASECSL, SFT.FT_ALIQCSL, SFT.FT_VALCSL , SFT.FT_BASEINS, SFT.R_E_C_N_O_ , " + CRLF
	cQuery += "             SF4.F4_FINALID, SF4.F4_TEXTO  , SF4.F4_ICM    , SF4.F4_IPI    , SF4.F4_CREDICM, SF4.F4_CREDIPI, SF4.F4_DUPLIC , " + CRLF
    cQuery += "             SW6.W6_DTREG_D, SW6.W6_DI_NUM , VRK.VRK_OPCION, SW9.W9_TX_FOB , SC7.C7_NUM    , SC7.C7_OPER   , C7_XREQUIS    , " + CRLF
	cQuery += "             SB1.B1_DESC, SB1.B1_XDESCL1, SB1.B1_GRUPO, SB1.B1_POSIPI, SB1.B1_CEST, SB1.B1_ORIGEM, SB1.B1_EX_NCM, SB1.B1_EX_NBM, SB1.B1_GRTRIB, SB1.B1_XGPBEM " + CRLF
	cQuery += " ORDER BY SD1.D1_FILIAL, SD1.D1_EMISSAO, SD1.D1_DOC, SD1.D1_SERIE, SD1.D1_ITEM, SD1.D1_FORNECE, SD1.D1_LOJA "		+ CRLF

	cQuery := ChangeQuery(cQuery)

    MemoWrite("C:\Users\antonio.poliveira\Downloads\ZRel0003_SQL.txt", cQuery)

	// Executa a consulta.
	MPSysOpenQuery(cQuery, cAliasTMP)

Return

/*
=====================================================================================
Programa.:              ZRel0003
Autor....:              CAOA - Fagner Ferraz Barreto
Data.....:              26/02/20
Descricao / Objetivo:   Realiza consulta na tabela CDA e alimenta as variaveis de IPI
Doc. Origem:            
Solicitante:            
Uso......:              zRel0002
Obs......:
=====================================================================================
*/
Static Function ZRel0003( nVlIPIRegi, nVlIPIPres, cEspecie, cDoc, cSerie, cCodCli, cCodLoja, cItem )

	Local aArea		:= GetArea() 
	Local cAliasTRB	:= GetNextAlias()
	Local cQry 		:= ""

	Default cEspecie	:= ""
	Default cDoc 		:= ""
	Default cSerie 		:= ""
	Default cCodCli		:= ""
	Default cCodLoja	:= ""
	Default cItem		:= ""

	If Select( cAliasTRB ) > 0
		( cAliasTRB )->( DbCloseArea() )
	EndIf

	cQry := " SELECT " + CRLF
    cQry += "     CDA.CDA_CODLAN " + CRLF
    cQry += "   , CDA.CDA_VALOR " + CRLF
	cQry += " FROM "
    cQry += "    " + RetSQLName( 'CDA' ) + " CDA " + CRLF
	cQry += " WHERE "
    cQry += "       CDA.CDA_FILIAL = '" + FWxFilial('SF2') + "' " + CRLF
	cQry += " 	AND CDA.CDA_ESPECI = '" + cEspecie + "' "		  + CRLF
	cQry += " 	AND CDA.CDA_NUMERO = '" + cDoc     + "' "		  + CRLF
	cQry += " 	AND CDA.CDA_SERIE  = '" + cSerie   + "' "		  + CRLF
	cQry += " 	AND CDA.CDA_CLIFOR = '" + cCodCli  + "' "		  + CRLF
	cQry += " 	AND CDA.CDA_LOJA   = '" + cCodLoja + "' "		  + CRLF
	cQry += " 	AND CDA.CDA_NUMITE = '" + cItem    + "' "		  + CRLF
	cQry += " 	AND CDA.D_E_L_E_T_ = ' ' "						  + CRLF

	cQry := ChangeQuery(cQry)

	// Executa a consulta.
	MPSysOpenQuery(cQry, cAliasTRB)

	DbSelectArea( cAliasTRB )
	( cAliasTRB )->( dbGoTop() )	
	While ( cAliasTRB )->( !Eof() )
		
		If AllTrim( ( cAliasTRB )->CDA_CODLAN ) == '012' //-- Credito Regional IPI, com base nos registros atuais, não há registro para este código na tabela CC6
			nVlIPIRegi := ( cAliasTRB )->CDA_VALOR
		ElseIf AllTrim( ( cAliasTRB )->CDA_CODLAN ) == '013' //-- Credito presumido IPI, com base nos registros atuais, não há registro para este código na tabela CC6
			nVlIPIPres := ( cAliasTRB )->CDA_VALOR
		EndIf

		( cAliasTRB )->( DbSkip() )
	EndDo
	
	( cAliasTRB )->( DbCloseArea() )
	RestArea( aArea )
Return



/*
=======================================================================================
Programa.:              zSelNfs3
Autor....:              CAOA - Sandro Ferreira
Data.....:              26/06/2024
Descricao / Objetivo:   Monta markbrowse para seleção de notas fiscais   
Solicitante:			Thaynara
Gap:					    
=======================================================================================
*/
Static Function zSelNfs3()
    Local oMarkBrw  := Nil
    Local cMark     := GetMark()
	Local cAliasQry	:= GetNextAlias()

    oMarkBrw := FWMarkBrowse():New()
    oMarkBrw:SetDescription("Selecionar Notas Fiscais")
    oMarkBrw:SetAlias("SF3")
    oMarkBrw:SetFieldMark( "F3_OK" )
    oMarkBrw:SetMark( cMark, "SF3", "F3_OK" )
    oMarkBrw:SetMenuDef('')
	oMarkBrw:SetFilterDefault("@"+zFilNf3())
    oMarkBrw:DisableReport()
    oMarkBrw:AddButton( "Confirmar", {|| Self:End()} )
    oMarkBrw:Activate()

    BeginSql Alias cAliasQry
        SELECT R_E_C_N_O_ AS RECSF3, F3_NFISCAL
        FROM %Table:SF3% SF3
        WHERE SF3.F3_OK = %Exp:cMark%
        AND SF3.%NotDel%
    EndSql
    
    (cAliasQry)->( DbGoTop() )
    While (cAliasQry)->( !Eof() )

		//--Carrega notas fiscais selecionadas
        If Empty(__cSelNfs)
            __cSelNfs := AllTrim( ( cAliasQry )->F3_NFISCAL )
        Else
            __cSelNfs := __cSelNfs + ";" + AllTrim( ( cAliasQry )->F3_NFISCAL )
        EndIf
        
        //--Limpa marcação
        SF3->( DbGoTo( ( cAliasQry )->RECSF3 ) )
        RecLock("SF3", .F.)
        SF3->F3_OK := ""
        SF3->( MsUnLock() )

        (cAliasQry)->( DbSkip() )

    EndDo

    (cAliasQry)->( DbCloseArea() )
    oMarkBrw:DeActivate()

Return

/*
=======================================================================================
Programa.:              zFilNf3
Autor....:              CAOA - Sandro Ferreira
Data.....:              26/06/2024
Descricao / Objetivo:   Filtra notas fiscais
=======================================================================================
*/
Static Function zFilNf3()
	Local cFiltro := ""

 	cFiltro += " SF3.D_E_L_E_T_ = ' ' " + CRLF
	cFiltro += fMkSQLBt("SF3.F3_FILIAL" , MV_PAR01      , MV_PAR02      ) //"      F3_FILIAL  BETWEEN  '" + MV_PAR01         + "'  AND '" + MV_PAR02        + "' " + CRLF
	cFiltro += fMkSQLBt("SF3.F3_ESPECIE", MV_PAR03      , MV_PAR04      ) //"  AND F3_ESPECIE BETWEEN  '" + MV_PAR03         + "'  AND '" + MV_PAR04        + "' " + CRLF
   	cFiltro += fMkSQLBt("SF3.F3_NFISCAL", MV_PAR05      , MV_PAR06      ) //"  AND F3_NFISCAL BETWEEN  '" + MV_PAR05         + "'  AND '" + MV_PAR06        + "' " + CRLF
	cFiltro += fMkSQLBt("SF3.F3_SERIE"  , MV_PAR07      , MV_PAR08      ) //"  AND F3_SERIE   BETWEEN  '" + MV_PAR07         + "'  AND '" + MV_PAR08        + "' " + CRLF
	cFiltro += fMkSQLBt("SF3.F3_CLIEFOR", MV_PAR09      , MV_PAR10      ) //"  AND F3_CLIEFOR BETWEEN  '" + MV_PAR09         + "'  AND '" + MV_PAR10        + "' " + CRLF
	cFiltro += fMkSQLBt("SF3.F3_ENTRADA", DToS(MV_PAR11), DToS(MV_PAR12)) //"	AND F3_ENTRADA BETWEEN '" + DToS( MV_PAR11 )  + "' AND '" + DToS( MV_PAR12 )  + "' " +CRLF
	cFiltro += fMkSQLBt("SF3.F3_EMISSAO", DToS(MV_PAR13), DToS(MV_PAR14)) //"	AND F3_EMISSAO BETWEEN '" + DToS( MV_PAR13 )  + "' AND '" + DToS( MV_PAR14 )  + "' " +CRLF

Return cFiltro

/*/{Protheus.doc} fMkSQLBt
Cria o criterio de busca SQL
@type function
@version 1.00
@author felizardo.luiz
@since 29/10/2025
@param cCampo , character, Nome do campo
@param cValor1, character, Valor 1
@param cValor2, character, Valor 2
@return character, instrucao SQL
/*/
Static Function fMkSQLBt(cCampo, cValor1, cValor2)

    Local   cRet    := ""
    
    Default cCampo  := ""
    Default cValor1 := ""
    Default cValor2 := ""

    Do Case
        Case !Empty(cValor1) .AND. !Empty(cValor2)
            Do Case
                Case cValor1 == cValor2
                    cRet := " AND " + cCampo + " = '" + cValor1 + "' " + CRLF
                OtherWise
                    cRet := " AND " + cCampo + " BETWEEN '" + cValor1 + "' AND '" + cValor2 + "' " + CRLF 
            EndCase

        Case !Empty(cValor1) .AND. Empty(cValor2)
            cRet := " AND " + cCampo + " >= '" + cValor1 + "' " + CRLF

        Case Empty(cValor1) .AND. !Empty(cValor2)
            If AllTrim(cValor2) != Replicate("Z", Len(AllTrim(cValor2)))
               cRet := " AND " + cCampo + " <= '" + cValor2 + "' " + CRLF
            EndIf
    EndCase

Return(cRet)
